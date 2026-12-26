The WireGuard key comes from ProtonVPN. The NZBGet password is one you create.

## WireGuard private key
1. Sign in to Proton’s WireGuard configuration page.
2. Create a configuration named media1, selecting Linux.
3. Enable NAT-PMP / Port Forwarding and choose a P2P-capable server.
4. Download the .conf file and open it locally.
5. Copy the value after PrivateKey = under [Interface].
Put that value into your private .env:
WIREGUARD_PRIVATE_KEY='paste-the-private-key-here'
Use PrivateKey, not the server’s PublicKey. Gluetun documents this configuration method. ProtonVPN setup

## NZBGet password

Generate a strong password in your password manager and set:

```
NZBGET_USER=admin 
NZBGET_PASS='your-generated-password'
```

These credentials protect the NZBGet web interface at http://localhost:6789

Save both in:
`.env` at the repository root

## Environment deployment

All seven Arr/VPN/download containers use `restart: unless-stopped`, so Docker
restores running services after a reboot and restarts failed containers. 

After deploying, check `sudo docker compose --project-directory /opt/media ps`
and verify Gluetun is healthy and qBittorrent's forwarded port matches as below.

From `ansible/`, load the repository-root environment before running a playbook:

```sh
set -a
. ../.env
set +a
```

The role renders only media paths/IDs, ProtonVPN and NZBGet settings into
`/opt/media/.env` (root:root, 0600). qBittorrent API tasks read exported
`QBITTORRENT_USER` and `QBITTORRENT_PASS` on the controller; those credentials
are not copied into the Compose environment.

## Automatic ProtonVPN port forwarding

Use Gluetun's native `VPN_PORT_FORWARDING_UP_COMMAND` and
`VPN_PORT_FORWARDING_DOWN_COMMAND` in the Compose file. On forwarding events,
the up hook applies Proton's assigned port and VPN interface to qBittorrent;
the down hook selects loopback and resets the port. Gluetun's firewall stays
enabled. There is no background synchronizer, extra control API configuration,
custom container service, or automated outage-test helper.

qBittorrent's localhost authentication bypass is enabled for these hooks in
the shared VPN namespace. LAN WebUI access still requires authentication.
Ansible reads the current forwarded port and applies it once after configuring
qBittorrent, covering the initial hook running before the WebUI is ready.
Later changes are event-driven; if qBittorrent was stopped during a forwarding
event, rerun the playbook to reconcile its port.

Deploy from `ansible/`:

```sh
set -a
. ../.env
set +a
ansible-playbook playbooks/media1.yml --limit media1 --tags media-mount,media-arr
```

### Check the forwarding port

On the media server run:

```sh
sudo docker exec media-gluetun-1 cat /tmp/gluetun/forwarded_port
```

Compare the allocated port with qBittorrent's connection settings. 
Go to qBittorrent: Options → Connection → listening port
The port numbers should be identical.

Also confirm Options → Advanced → Network interface is tun0.

Gluetun's current native port file is `/tmp/gluetun/forwarded_port`; the documented API
notes this file is planned for removal in v4, so that one-time Ansible read
will need adjustment if a later `latest` image removes it.

Reference: https://github.com/qdm12/gluetun-wiki/blob/main/setup/advanced/vpn-port-forwarding.md

### Test connection

On the host run:

1. Check TCP
```sh
sudo docker exec media-qbittorrent-1 python3 -c \
'import socket; socket.create_connection(("1.1.1.1",443),5).close(); print("TCP reachable")'
```

Expected output: `TCP reachable`

2. Stop Gluetun and connection
```sh
sudo docker stop media-gluetun-1
sudo docker exec media-qbittorrent-1 python3 -c \
'import socket; socket.create_connection(("1.1.1.1",443),5).close(); print("TCP reachable")'
```

Expect a timeout or network error. If it prints TCP reachable, the blocking test failed—don’t start downloads. This tests loss of the VPN container while qBittorrent remains running.

Expected output:
```
Traceback (most recent call last):
  File "<string>", line 1, in <module>
    import socket; socket.create_connection(("1.1.1.1",443),5).close(); print("TCP reachable")
                   ~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.14/socket.py", line 878, in create_connection
    raise exceptions[0]
  File "/usr/lib/python3.14/socket.py", line 863, in create_connection
    sock.connect(sa)
    ~~~~~~~~~~~~^^^^
OSError: [Errno 101] Network unreachable
```

3. Restore connection

```sh
sudo docker start media-gluetun-1
sudo docker inspect -f '{{.State.Health.Status}}' media-gluetun-1
```

Wait until the status is reported as `healthy` then run:

```sh
sudo docker restart media-qbittorrent-1
```

4. On ansible local machine, run the playbook again to reconcile port

6. On media host verify incoming reachability

```sh
sudo docker exec media-gluetun-1 wget -T 10 -O- https://api.ipify.org
```

## Eweka and application connections

NZBGet's `ArticleCache` is managed at 512 MiB. In the initial NAS-backed download
tests, enabling this cache improved average speed from 7.33 MB/s to 45.1 MB/s;
the faster job's average included time before the change. `WriteBuffer` remains
unchanged at its current setting.

Fill these entries in the repository-root `.env` before running media1 again:

```dotenv
EWEKA_USERNAME=''
EWEKA_PASSWORD=''
EWEKA_CONNECTIONS=20
RADARR_API_KEY=''
SONARR_API_KEY=''
PROWLARR_API_KEY=''
BAZARR_API_KEY=''
```

Use the Eweka Usenet login, separate from NZBGet's WebUI credentials. Copy the
existing API keys from each application's settings; do not regenerate keys.
Keep the connection count within your Eweka account entitlement. Load the root
file with `set -a; . ../.env; set +a` from `ansible/`, then run:

```sh
ansible-playbook playbooks/media1.yml --limit media1 --tags media-mount,media-arr
```

The role updates NZBGet's Server1 to news.eweka.nl:563 with TLS and certificate
checks, sets NAS download/intermediate paths and the movies/tv categories, and
restarts only NZBGet when its configuration changes. Other NZBGet options are
preserved. This manages Server1 and category slots 1/2; do not reuse these slots
for unrelated providers/categories. Keep the queue empty for initial setup.

| Connection | Address used between containers |
| --- | --- |
| Radarr/Sonarr -> NZBGet | nzbget:6789 |
| Radarr/Sonarr -> qBittorrent | gluetun:8080 |
| Prowlarr -> Radarr | http://radarr:7878 |
| Prowlarr -> Sonarr | http://sonarr:8989 |
| Radarr/Sonarr -> Prowlarr | http://prowlarr:9696 |
| Bazarr -> Radarr/Sonarr | radarr:7878 / sonarr:8989 |

Radarr root: /data/nas1/library/movies. Sonarr root: /data/nas1/library/tv.
Both download clients use movies/tv categories. No remote path mappings are
needed because container paths are consistent. Root folders are added if
missing; named NZBGet/qBittorrent connections and Prowlarr app connections are
created or updated rather than duplicated. Other connections remain intact.
Prowlarr uses Full Sync for these apps. Download-client automatic removal stays
off initially. Priorities apply within a protocol; quality/delay profiles
control cross-protocol selection and will be finalized with 1080p profiles.

Settings are reapplied on each run, matching the simple qBittorrent approach;
API writes report changed. All credential-bearing tasks hide output. Only
needed credentials are persisted in each application's own private configuration;
the complete root `.env` is never copied to a VM. Additional API credentials
are controller-side and do not enter the generated Compose environment.

After deployment, use NZBGet's news-server test and the applications' connection
tests. An authorized end-to-end test download remains a subsequent step.
This configuration creates no monitored titles and initiates no downloads.
Jellyfin deployment and GPU maintenance remain pending.

### Connection Tests

| Interface | Check |
|---|---|
| NZBGet | Settings → News-Servers → **Test Connection** for Eweka |
| Radarr| Settings → Download Clients → **Test** NZBGet and qBittorrent |
| Sonarr| Settings → Download Clients → **Test** both clients |
| Prowlarr| Settings → Apps → **Test** Radarr and Sonarr |
| Bazarr | Test its Radarr and Sonarr connections |

## NZBGeek and English subtitles

Fill the new placeholders in the repository-root `.env`:

```dotenv
NZBGEEK_API_KEY='your-NZBGeek-account-API-key'
OPENSUBTITLES_USERNAME='your-OpenSubtitles.com-username'
OPENSUBTITLES_PASSWORD='your-OpenSubtitles.com-password'
```

Use NZBGeek's account API key, separate from Prowlarr's API key, and an
OpenSubtitles.com account. Export the root `.env` and run the same media1 command
above. These credentials stay out of the generated Compose `.env`; the API
tasks hide their output and store credentials in the relevant application's
configuration.

The role creates or updates the indexer named `NZBgeek`, using Prowlarr's built-in
NZBgeek definition and existing `Standard` sync profile, then requests an app
indexer sync. Keep that profile's RSS, automatic and interactive search enabled.
Other indexers remain intact. The Standard profile must retain its default name.

Bazarr gets an `English` profile for full English subtitles, including when the
audio is English, with English selected as the default for new series and movies.
Embedded English subtitles count as available; external subtitles use a language
suffix. OpenSubtitles.com is enabled alongside existing providers. Other profiles
and enabled languages are preserved. The English profile is managed by Ansible
and reapplied on each run. Existing titles do not get reassigned automatically;
if you have already imported any, select English for them in Bazarr's editor.

Manual checks after the playbook:

1. Prowlarr → Indexers → NZBgeek → Test. Confirm it succeeds.
2. Radarr and Sonarr → Settings → Indexers: confirm NZBgeek appears and Test passes.
   If the queued sync has not finished, use Prowlarr's Sync App Indexers action.
3. Bazarr → Settings → Providers: confirm OpenSubtitles.com is enabled with your
   account. Check System → Providers for authentication errors or throttling.
4. Bazarr → Settings → Languages: confirm English is enabled, the English profile
   contains full English subtitles, and both default profile selections are English.
5. With an authorized test file imported later, confirm its assigned profile is
   English and try a manual subtitle search. If a matching subtitle exists, download
   it and check the `.en.srt` file beside the video. No result can simply mean the
   provider has no matching subtitles; it does not prove a connection failure.

GPU maintenance remains pending. No automated Python tests are added.

API references:
[Prowlarr NZBgeek definition](https://github.com/Prowlarr/Prowlarr/blob/develop/src/NzbDrone.Core/Indexers/Definitions/Newznab/Newznab.cs),
[Bazarr settings API](https://github.com/morpheus65535/bazarr/blob/master/bazarr/api/system/settings.py).

## 1080p quality profiles

The role creates or updates `HD-1080p` in both Radarr and Sonarr with three API
tasks per app. The profile body is defined directly in `tasks/quality-profile.yml`,
with no separate template. It reads quality IDs and ordering from each app's schema.
WEBRip-1080p, WEBDL-1080p and Bluray-1080p are allowed; other qualities,
including Remux, HDTV, lower resolutions and 4K, are disabled. Upgrades are
enabled with Bluray-1080p as the cutoff. This allows upgrades from web sources
to Blu-ray, which can increase storage use. Global quality size limits are not
changed; the managed profile uses schema defaults for any per-profile size
fields. This does not guarantee a particular file size.

Run the normal media1 command above after exporting the root `.env`; no new
credentials are required. The profile uses the existing Radarr/Sonarr API keys.
API writes report changed on each run. Other profiles and title assignments are
preserved. Ansible manages the named profile's allowed qualities, ordering,
upgrade switch and cutoff; edit the role defaults for permanent changes.

Manual checks:

1. In each app, open Settings → Profiles → HD-1080p.
2. Confirm only the three 1080p qualities above are checked, upgrades are enabled
   and Upgrade Until is Bluray-1080p.
3. Select HD-1080p when adding each movie/series. For existing titles, use the
   movie/series editor to change their profile without starting a search.

This is a resolution/source profile; it does not enforce SDR, video codec or
English audio. Bazarr's English subtitle profile remains separate. HDR/codec
rules would require additional custom formats. No titles are added and no
searches/downloads are started by these tasks. GPU maintenance remains pending.

Schema API references:
[Radarr](https://github.com/Radarr/Radarr/blob/develop/src/Radarr.Api.V3/Profiles/Quality/QualityProfileSchemaController.cs),
[Sonarr](https://github.com/Sonarr/Sonarr/blob/develop/src/Sonarr.Api.V3/Profiles/Quality/QualityProfileSchemaController.cs).
