# Jellyfin

Jellyfin runs on media1 in its own Compose project at `/opt/jellyfin`, separate
from the Arr stack. The role checks the NAS mount, creates directories, copies
Compose, renders its environment and starts the container. No GPU changes or
automatic API setup are included.

- The official `jellyfin/jellyfin:latest` image runs as the media UID/GID from
the root `.env`. 
- Configuration and plugins live under `/opt/jellyfin/config`
- Cache and temporary transcodes live under `/opt/jellyfin/cache` 
- Media is mounted as read-only at `/data/nas1/library` 
  - Jellyfin cannot delete the library or write metadata/subtitles alongside videos through this mount 
- Bazarr still manages subtitles using its own writable mount.

## Deploy

From `ansible/`, using the existing root environment (no new secrets needed):

```sh
set -a
. ../.env
set +a
ansible-playbook playbooks/media1.yml --limit media1 --tags media-mount,jellyfin
```

This selects the media mount and Jellyfin tasks, without running media-arr or
NAS dataset tasks. The role assumes Docker and the media account are already
installed by the existing media1 playbook.

## First setup and manual checks

1. Open localhost:8096 and complete the wizard. Create an admin account
   with a unique password. Keep that password in your password manager.
2. Add a Movies library at `/data/nas1/library/movies` and a Shows library at
   `/data/nas1/library/tv`. Select English for metadata language as appropriate.
3. Leave remote connections and automatic router port mapping disabled for this
   initial LAN setup. Do not forward port 8096 on the router.
4. Finish setup and let the library scan complete. Confirm the test movie appears.
5. In the user's playback/subtitle settings, select English and subtitle mode
   Always if English subtitles should also display for English audio.
6. Leave Dashboard → Playback → Transcoding → Hardware acceleration set to None.
   Play the test movie at original quality and select its English subtitle track.
7. Check the admin dashboard's active session playback information for Direct
   Play, Remux or Transcoding. CPU transcoding can be demanding; direct playback
   does not need GPU passthrough. Stop playback if software transcoding struggles.

On media1, inspect status/logs if needed:

```sh
sudo docker ps --filter name=jellyfin
sudo docker logs --tail 80 jellyfin
```

Connect laptop/iOS/Apple TV clients manually to jellyfin. 

Plugins can be managed from Jellyfin's dashboard
independently of the Arr stack. 


The VM disk holds config, cache and transcodes.

Also verify GPU maintenance and hardware transcoding.

Reference: [Jellyfin's official container instructions](https://jellyfin.org/docs/general/installation/container/).
