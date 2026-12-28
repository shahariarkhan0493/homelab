# Homepage on infra1

Ansible manages `/opt/homepage` and the dashboard configuration. The browser
address is `http://<INFRA1_IP>:3002`; Homepage also listens on port 3002 inside
the container. Export the repository-root `.env` before running Ansible.

## Dashboard

| Group | Applications |
| --- | --- |
| Infrastructure | Proxmox, Homelab Repository |
| Monitoring | Grafana, Prometheus, Uptime Kuma |
| Media | Jellyfin, Jellystat, Seerr, Radarr, Sonarr, Bazarr |
| Downloads | qBittorrent, NZBGet, Prowlarr |
| Photos | Immich |

The header includes a greeting and date/time. Docker cards include
container state through the Docker integration. Databases, caches, exporters,
Gluetun, and image-renderer sidecars are intentionally not application cards.
App-specific API widgets are not enabled; their credentials are not needed for
discovery or Docker status.

## Automatic discovery

Homepage runs on infra1, but the Docker apps also run on media1 and immich etc. To discover those apps, Homepage needs to ask each host’s Docker engine which containers exist and read their homepage.* labels.

A discovery proxy is used to provide this connection.

Homepage discovers labeled containers on the configured Docker engines.
The labels live beside each app in its Compose file, so there is no duplicate
application list in `services.yaml`. Proxmox and the GitHub repository link
are defined there. Compose resolves `INFRA1_IP`, `MEDIA1_IP`, and `IMMICH_IP`
from each service's generated `.env`; all originate in the root `.env`.

For a future application on an existing Docker host, add labels to its Compose
service and deploy that service normally:

```yaml
labels:
  homepage.group: Media
  homepage.name: Example
  homepage.icon: mdi-application
  homepage.href: "http://${MEDIA1_IP:?Set MEDIA1_IP}:1234"
  homepage.description: Example application
```

Homepage then discovers it without a dashboard configuration change. A new
Docker host also needs a discovery endpoint and an entry in `docker.yaml.j2`.
This is label-based discovery, not network scanning. Existing containers must
be recreated with the labels before their cards can appear.

Reference: https://gethomepage.dev/configs/docker/#automatic-service-discovery

## Docker access

On infra1, Homepage reaches an unpublished socket-proxy container over the
Compose network. Homepage itself has no Docker socket mount. On media1 and
immich, the Homepage role’s `tasks/discovery.yml` installs a socket proxy behind Nginx:

- The socket proxy allows container reads and rejects POST operations.
- Nginx binds port 2376 to the host's inventory address and permits only GET/HEAD
  requests originating from infra1's inventory address.
- The raw socket proxy is never published on a host port. Its internal port is
  2375; the Nginx listener is 2376.

The remote connection is HTTP on the trusted private LAN, not TLS (despite the
chosen port). Container metadata, including labels and container environment
values accessible through inspection, is available to the authorised reader.
Changing `INFRA1_IP` requires updating both remote proxies as well as Homepage so the source-address rules match.

Reference: https://gethomepage.dev/configs/docker/#using-docker-socket-proxy

## Deployment through infra1

All Homepage deployment tasks and configuration live in this role. From
`ansible/`, export the repository-root environment and run the infra1 playbook:

```sh
set -a
. ../.env
set +a
ansible-playbook playbooks/infra1.yml
```

To run only the Homepage role:

```sh
ansible-playbook playbooks/infra1.yml --tags homepage
```

`tasks/main.yml` orchestrates three stages:

1. `tasks/labels.yml` delegates label updates to infra1, immich, and media1.
2. `tasks/discovery.yml` delegates proxy configuration to media1 and immich.
3. `tasks/dashboard.yml` configures Homepage on infra1.

Application projects and Docker must already exist. The controller needs SSH
and sudo access to all three hosts, including when the play targets only infra1.
Remote addresses and SSH users come from the inventory. The remote Compose
project remains `/opt/homepage-discovery` on media1 and immich.

The label tasks merge Homepage labels from the repository into each deployed
Compose file, preserving its image versions and other settings. They migrate
`MEDIA_BIND_IP` to `MEDIA1_IP` in the media projects and add the host address to
each project's `.env`. Existing files are backed up before modification.
Application images are not pulled, no application API setup tasks run, and
Jellyfin's existing GPU override is retained.

Use `--tags homepage-labels`, `--tags homepage-discovery`, or
`--tags homepage-dashboard` to select a stage. Use `--check` for a dry run.
`--skip-tags homepage` excludes all three stages. Runtime HTTP checks skip in
check mode, as do container tasks before a project's first deployment.

The immich and media1 playbooks do not import Homepage tasks. Their application
roles still deploy their complete repository Compose files and environment
templates, including other pending application changes. A full infra1 playbook
run likewise applies its other roles; use `--tags homepage` to scope it.
