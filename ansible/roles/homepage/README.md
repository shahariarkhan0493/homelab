# Homepage on infra1

Ansible manages `/opt/homepage` and the dashboard configuration. The browser
address is `http://<INFRA1_IP>:3002`; Homepage also listens on port 3002 inside
the container. Export the repository-root `.env` before running Ansible.

## Dashboard

| Group | Applications |
| --- | --- |
| Infrastructure | Proxmox |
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
application list in `services.yaml`. Only Proxmox, which is not a Docker app,
is defined there. Compose resolves `INFRA1_IP`, `MEDIA1_IP`, and `IMMICH_IP`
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
