"""Read-only NAS and Immich checks for Debian Node Exporter's textfile collector."""
import socket
import subprocess
import sys
import time
from pathlib import Path

role, nas = sys.argv[1:]
samples = []


def run(*cmd):
    return subprocess.check_output(cmd, text=True, timeout=8).strip()


def check(name, probe):
    try:
        ok = bool(probe())
    except (OSError, subprocess.SubprocessError) as error:
        print(name, error, file=sys.stderr)
        ok = False
    samples.append(f'homelab_storage_up{{check="{name}"}} {int(ok)}')


def latest(name, timestamps):
    stamp = max(timestamps, default=0)
    samples.append(f'homelab_storage_last_seconds{{source="{name}"}} {int(stamp)}')


def exports():
    paths = run('exportfs', '-s').splitlines()
    return all(any(line.split()[0] == path and client + '(' in line for line in paths)
               for path, client in [('/tank/immich', '192.168.1.5'),
                                    ('/tank/backups/proxmox', '192.168.1.2')])


def smb():
    return (run('systemctl', 'is-active', 'smbd') == 'active'
            and run('testparm', '-s', '--section-name=documents', '--parameter-name=path')
            == '/tank/documents' and Path('/tank/documents').is_mount())


def port(number):
    with socket.create_connection((nas, number), timeout=3):
        return True


def mount():
    source, kind, opts = run('findmnt', '-nro', 'SOURCE,FSTYPE,OPTIONS',
                             '-M', '/mnt/immich').split()
    return source == nas + ':/tank/immich' and kind in ('nfs', 'nfs4') and 'rw' in opts.split(',')


def library():
    return run('docker', 'exec', 'immich_server', 'sh', '-ec', """
        grep -F ' /data ' /proc/self/mountinfo | grep -F ' $SOURCE ' >/dev/null
        for folder in backups encoded-video library profile thumbs upload; do
            test -w "/data/$folder"
            test -s "/data/$folder/.immich"
            cat "/data/$folder/.immich" >/dev/null
        done
        echo ok
    """.replace('$SOURCE', nas + ':/tank/immich')) == 'ok'


def completed_vms():
    for log in Path('/tank/backups/proxmox/dump').glob('vzdump-qemu-100-*.log'):
        archive = log.with_suffix('.vma.zst')
        if archive.is_file() and archive.stat().st_size and 'Finished Backup of VM 100 ' in log.read_text():
            yield archive.stat().st_mtime


if role == 'nas':
    check('NFS exports', exports)
    check('SMB documents', smb)
    for dataset, label, suffix in [
        ('tank/documents', 'Documents hourly', '_hourly'),
        ('tank/immich', 'Immich daily', '_daily'),
    ]:
        snaps = run('zfs', 'list', '-Hpr', '-t', 'snapshot', '-o', 'name,creation', dataset)
        latest(label, (int(row.split('\t')[1]) for row in snaps.splitlines()
                       if row.startswith(dataset + '@autosnap_')
                       and row.split('\t')[0].endswith(suffix)))
    latest('Proxmox VM 100', completed_vms())
    latest('Immich database', (p.stat().st_mtime for p in Path('/tank/immich/backups').glob(
        'immich-db-backup-*.sql.gz') if p.stat().st_size and time.time() - p.stat().st_mtime > 300))
elif role == 'immich':
    check('NFS TCP', lambda: port(2049))
    check('SMB TCP', lambda: port(445))
    check('Immich mount', mount)
    check('Immich data', library)
else:
    raise ValueError(role)

samples.append(f'homelab_storage_collected_seconds {int(time.time())}')
dest = Path('/var/lib/prometheus/node-exporter/storage.prom')
tmp = dest.with_suffix('.tmp')
tmp.write_text('\n'.join(samples) + '\n')
tmp.chmod(0o644)
tmp.replace(dest)
