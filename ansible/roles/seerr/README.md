# Seerr request service

Seerr has its own Compose project at `/opt/seerr` and uses the official
`ghcr.io/seerr-team/seerr:latest` image. It stores its SQLite database and settings
locally in `/opt/seerr/config` owned by the image's default UID/GID 1000. It does
not mount the media library. It can restart automatically without NAS mounts.

## Deploy and connect

From `ansible/`:

```sh
set -a
. ../.env
set +a
ansible-playbook playbooks/media1.yml --limit media1 --tags seerr
```

Open http://192.168.1.6:5055 and complete initial setup with Jellyfin at
http://192.168.1.6:8096. Select and scan the Movies and Shows libraries, and
import Jellyfin users. Use a separate non-admin Jellyfin account for daily
viewing and requesting; keep admin access for managing services.

Connect the existing apps in the wizard or Settings → Services:

| Setting | Radarr | Sonarr |
| --- | --- | --- |
| Host | 192.168.1.6 | 192.168.1.6 |
| Port | 7878 | 8989 |
| SSL | Off | Off |
| URL base | Empty | Empty |
| API key | Existing RADARR_API_KEY in root .env | Existing SONARR_API_KEY in root .env |
| Default server | On | On |
| 4K server | Off | Off |
| Quality profile | HD-1080p | HD-1080p |
| Root folder | /data/nas1/library/movies | /data/nas1/library/tv |
| Enable scan | On | On |
| Automatic search after approval | On | On |

For Radarr minimum availability choose Released. Test each connection and save.
Use LAN addresses because these are separate Compose networks; `radarr`,
`sonarr` and `jellyfin` do not automatically resolve across them. This initial
setup uses the UI rather than editing Seerr's database or automating login.
The generated service `.env` contains only the bind IP. Existing Arr keys come
from the private root `.env` and are entered into Seerr's private app config.

## Require approval

In Settings → Users → Default Permissions, grant Request access, but leave all
Auto-Approve and Admin permissions off. Apply the same permissions explicitly
to existing imported users: changing defaults only affects new users. Keep
Manage Requests for your approver account. Admin requests automatically bypass
approval, so test with a normal user, not the Seerr owner/admin.

With an authorized title not yet in your library:

1. Submit a request as the normal user; confirm it is Pending Approval and the
   title has not yet been added by Seerr to Radarr/Sonarr.
2. Approve it as admin. Confirm it arrives in the correct app with HD-1080p
   and the correct root folder. Availability depends on indexer results.
3. Confirm download and import, then run a Jellyfin library scan if needed.
   Real-time scanning on NFS may not pick up every change; retain a scheduled
   library scan in Jellyfin. Seerr marks it available after its library sync.
4. Check English subtitles in Bazarr and play it in Jellyfin/Moonfin.

## Moonfin on iOS and Mac

The app is Moonfin. Its companion Jellyfin plugin is currently named Moonbase.
In Jellyfin Dashboard → Plugins → Repositories add:

```
Name: Moonbase
URL: https://raw.githubusercontent.com/Moonfin-Client/Plugin/refs/heads/master/manifest.json
```

Install Moonbase from Catalog, then restart only Jellyfin on media1:

```sh
sudo docker restart jellyfin
```

In Plugins → Moonbase, enable the Seerr integration and set its URL to
http://192.168.1.6:5055. Keep Moonbase Sync enabled and save. In Moonfin, connect
to http://192.168.1.6:8096, then Settings → Integrations → Seerr → enable and
sign in using the normal Jellyfin user's credentials. The user must exist in
Seerr and have Request permission. Do not give end users an admin API key.

Start with LAN access. Remote access/Tailscale/reverse proxy configuration is
separate work; do not port-forward the Arr WebUIs. Request approval remains
enforced by Seerr regardless of which client submits the request.

```mermaid
flowchart TD
    U[Moonfin user] --> S[Seerr request]
    S --> P[Pending approval]
    P --> A[Admin approves]
    A --> R[Radarr or Sonarr]
    R --> I[Prowlarr indexers]
    R --> D[NZBGet or qBittorrent]
    D --> L[NAS import by Radarr or Sonarr]
    L --> B[Bazarr English subtitles]
    L --> J[Jellyfin library scan]
    B --> J
    J --> U
```

References: [Seerr Docker](https://docs.seerr.dev/getting-started/docker/),
[services](https://docs.seerr.dev/using-seerr/settings/services/),
[user defaults](https://docs.seerr.dev/using-seerr/settings/users/),
[Moonbase setup](https://github.com/Moonfin-Client/Plugin/wiki/Seerr-Setup).
