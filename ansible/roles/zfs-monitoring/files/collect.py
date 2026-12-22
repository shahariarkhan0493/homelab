"""Read OpenZFS status and publish one complete sample atomically."""
import json
from pathlib import Path
import subprocess
import time

pool = 'tank'
samples = []


def emit(metric, value, **labels):
    tags = ','.join(f'{k}={json.dumps(v)}' for k, v in dict(pool=pool, **labels).items())
    samples.append(f'nas_zfs_{metric}{{{tags}}} {int(value)}')


def run(*args):
    return subprocess.check_output(args, text=True, timeout=12)


status = json.loads(run('zpool', 'status', '-j', '--json-int', pool))['pools'][pool]
root = status['vdevs'][pool]
emit('online', status['state'] == 'ONLINE', state=status['state'])
emit('data_errors', status['error_count'])
for key, val in zip(['size', 'allocated', 'free'], run(
        'zpool', 'list', '-Hp', '-o', 'size,alloc,free', pool).split(), strict=True):
    emit(key + '_bytes', val)

members = 0
for group in root['vdevs'].values():
    if group['vdev_type'] != 'mirror':
        continue
    for disk in group['vdevs'].values():
        name = disk['name']
        online = disk['state'] == 'ONLINE'
        members += online
        emit('member_online', online, disk=name, state=disk['state'])
        for kind in ['read', 'write', 'checksum']:
            emit('errors', disk[kind + '_errors'], disk=name, kind=kind)
emit('mirror_members_online', members)

# ZFS replaces scan_stats during a new scrub or resilver.
scan = status.get('scan_stats') or {}
history = Path('/var/lib/nas-zfs') / str(status['pool_guid'])
last = json.loads(history.read_text()) if history.exists() else [0, 0, 0]
if scan.get('function') == 'SCRUB' and scan.get('state') == 'FINISHED':
    end = scan['end_time']
    updated = [end if not scan['errors'] else last[0], end - scan['start_time'], scan['errors']]
    if updated != last:
        tmp = history.with_suffix('.tmp')
        tmp.write_text(json.dumps(updated))
        tmp.replace(history)
emit('scrub_success_seconds', last[0])
emit('scrub_duration_seconds', last[1])
emit('scrub_errors', last[2])
emit('scan_active', scan.get('state') == 'SCANNING',
     operation=scan.get('function', 'NONE'), state=scan.get('state', 'NONE'))

for row in run('zfs', 'list', '-Hpr', '-o', 'name,used,usedbysnapshots,avail', pool).splitlines():
    dataset, used, snapshots, available = row.split('\t')
    emit('dataset_used_bytes', used, dataset=dataset)
    emit('snapshot_bytes', snapshots, dataset=dataset)
    emit('dataset_available_bytes', available, dataset=dataset)

emit('collected_seconds', time.time())
output = Path('/var/lib/prometheus/node-exporter/nas-zfs.prom')
tmp = output.with_suffix('.tmp')
tmp.write_text('\n'.join(samples) + '\n')
tmp.chmod(0o644)
tmp.replace(output)
