Install dependencies:
`ansible-galaxy collection list community.docker`

Run the following commands to check:
`ansible-inventory --host infra1`

`ansible infra1 -m ansible.builtin.ping`

## Deployment

Run from the Ansible directory with the environment exported. The full site
run configures nas1, immich and infra1 in order, then checks exporter
connectivity and Prometheus ingestion from infra1. Each host playbook can
also run independently. The monitoring tag assumes the applications and
Docker are already installed and skips Sanoid policy changes.

```sh
# Load the single private environment from the repository root
# Run this from the ansible/ directory.
set -a
. ../.env
set +a
```

```sh
# Deploy everything
ansible-playbook playbooks/site.yml

# Deploy individual hosts
ansible-playbook playbooks/nas1.yml
ansible-playbook playbooks/immich.yml
ansible-playbook playbooks/infra1.yml

# Configure monitoring across all hosts
ansible-playbook playbooks/site.yml --tags monitoring

# Configure snapshots only
ansible-playbook playbooks/nas1.yml --tags snapshots

# Deploy storage monitoring
ansible-playbook playbooks/site.yml --tags storage
```

## Single environment source

Keep deployment values in `../.env` (repository root), with mode `0600`.
`.env.example` at the repository root lists every setting. Existing variable
names are preserved; no database password or application setting was rotated.
The root file uses shell assignment syntax and must be loaded as shown above
before invoking Ansible. Ansible's environment lookup reads exported variables;
it does not automatically load `.env`. Source only your trusted local file.
Run playbooks from `ansible/` so the inventory, roles and filter plugin resolve.

Inventory addresses come from `PVE1_IP`, `INFRA1_IP`, `IMMICH_IP`, `NAS1_IP`,
and `MEDIA1_IP`. `ANSIBLE_SSH_USER` is the common SSH user; `PVE1_SSH_USER`
overrides it for pve1. Set these in the root `.env` before running any Ansible
command, including inventory inspection. Missing variables fail when resolved.

`HOMEPAGE_ALLOWED_HOSTS` uses a double-quoted shell assignment referencing
`${INFRA1_IP}`, so the IP is defined only once. Keep that assignment after
`INFRA1_IP` in `.env`; reload the environment after changing an address.
Add any other browser hostnames (including port `3002`) to this comma-separated list.
Only the Homepage setting is rendered to `/opt/homepage/.env`.


Roles render explicit subsets into root-owned, mode-0600 files:

| Role | Remote environment | Settings |
| --- | --- | --- |
| media-arr | `/opt/media/.env` | Media paths/IDs, ProtonVPN and NZBGet |
| immich | `/opt/immich/.env` | Immich paths, version, timezone and database |
| homepage | `/opt/homepage/.env` | Allowed browser hosts |
| grafana | `/opt/grafana/.env` | Grafana SMTP and alert settings |
| jellyfin | `/opt/jellyfin/.env` | Media paths/IDs only; preparation role, not yet started |

The Grafana SMTP password remains a separate `/opt/grafana/brevo.key` file.
Ansible sudo, Tailscale and qBittorrent API credentials stay controller-side;
they are not copied into those service environments. qBittorrent credentials
must match the existing WebUI account; setting them does not change its password.
The Jellyfin role remains commented out in `media1.yml` until its deployment
step. This migration does not start it or configure GPU passthrough.

Do not copy the complete root `.env` to a VM or pass it as an application's
`env_file`. Avoid `ansible-inventory --list`, rendered Compose output, or
verbose shell tracing when sharing logs that might contain secrets.

Local validation without connecting to any VM:

```sh
ansible-playbook playbooks/media1.yml --syntax-check
ansible-playbook playbooks/immich.yml --syntax-check
ansible-playbook playbooks/infra1.yml --syntax-check
```

Syntax checks alone do not evaluate templates or deploy remote `.env` files.

## Grafana image rendering service and SMART email

The Grafana role deploys the renderer on the private Compose network using
a shared token. Generate it once with `openssl rand -hex 32` and set
`GRAFANA_RENDERER_TOKEN` in the root .env before deployment.

Set these variables in the Git-ignored repository-root `.env` file. Use a Brevo SMTP key for the password.

```dotenv
GRAFANA_RENDERER_TOKEN=''
GRAFANA_SMTP_HOST='smtp-relay.brevo.com:587'
GRAFANA_SMTP_USER=''
GRAFANA_SMTP_FROM_ADDRESS=''
GRAFANA_SMTP_FROM_NAME='Homelab Grafana'
GRAFANA_SERVER_ROOT_URL=''
GRAFANA_ALERT_EMAIL=''
GRAFANA_SMTP_PASSWORD=''
```

Run from the Ansible directory in a subshell to limit the lifetime of exported variables.

```sh
(
  set -a
  . ../.env
  set +a
  ansible-playbook playbooks/infra1.yml --tags grafana
)
```

Only Grafana settings go to the remote Compose environment. Ansible mounts the password separately as a read-only file. Rerun after rotating the key.

## Storage services and backup freshness

With the environment above exported, run `ansible-playbook playbooks/site.yml --tags storage`.
The play targets nas1, immich and infra1. It assumes Debian Node Exporter on the
two storage probe hosts and an existing monitoring stack on infra1.

Each storage-probe.timer publishes an atomic sample every minute. Inspect
`systemctl status storage-probe.timer` and `journalctl -u storage-probe.service`
on the affected host if Grafana reports stale data. A missing or incomplete
sample has its own alert for each host.

- nas1 checks active NFS exports and the Samba documents share configuration.
  Immich checks TCP 2049 and 445, the NFS mount source and read-write option,
  and access to the six .immich markers inside immich_server. These checks do
  not authenticate an SMB user or create test files.
- Hourly snapshots for tank/documents have a two-hour limit. Daily snapshots
  for tank/immich have a 30-hour limit.
  Daily Proxmox VM 100 backups need a nonempty archive and a matching completion
  log. Immich database dumps must be nonempty and unchanged for five minutes.
  Both have a 30-hour limit. Freshness does not validate restores or cover
  original photos on the external NFS share.
- Update storage.py and storage-alerts.yml together if changing expected
  checks, export clients, VM IDs or backup schedules. Grafana provisions the
  Storage folder and routes firing and resolved messages via NAS Brevo.

### Sanoid retention

Edit `sanoid_datasets` in `playbooks/nas1.yml`. The role manages the entire
`/etc/sanoid/sanoid.conf` and backs up the previous file when it changes.
List every managed dataset here. Omitted retention periods default to zero.

| Dataset | Hourly | Daily | Weekly | Monthly |
| --- | ---: | ---: | ---: | ---: |
| tank/documents | 24 | 7 | 4 | 6 |
| tank/immich | 0 | 2 | 2 | 4 |

Preview with `ansible-playbook playbooks/nas1.yml --tags snapshots --check --diff`.
Remove the check flags to apply. The existing NAS probe picks up snapshots
on its next run. Use the site storage command above to update probes and
Grafana together. Snapshots share the pool with the originals and cannot
recover a lost pool.

## Homepage dashboard and discovery

The [Homepage role](roles/homepage/README.md) configures the dashboard on infra1
and discovers application containers through their Compose labels. Remote
Docker discovery on media1 and immich uses source-restricted, read-only proxies.
See the role README for the deployment order and private-LAN requirements.
`--skip-tags homepage` excludes both Homepage and its remote discovery proxies.
