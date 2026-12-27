# Jellyfin

Jellyfin runs on media1 in its own Compose project at `/opt/jellyfin`, separate
from the Arr stack. The role checks the NAS mount, creates directories, copies
Compose, renders its environment and starts the container. GPU access is
optional; initial Jellyfin setup remains in the browser.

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

## GPU passthrough

Run the relevant playbook to prepare VFIO:
`ansible-playbook playbooks/pve1-gpu.yml`

This creates `/etc/modprobe.d/media1-igpu.conf`, adds a marked VFIO module block to `/etc/initramfs-tools/modules`, and rebuilds initramfs when changed.

Once this passes: 
- Reboot pve.
- In Proxmox as root: Datacenter → Resource Mappings → PCI Devices → Add.
- Create `media1-igpu`, selecting node `pve1` and device `0000:00:02.0`.

Check if media1 host has the GPU:
```sh
lspci -nnk | grep -A3 -Ei 'VGA|display'
ls -l /dev/dri/
```

(This will be done via IaC)

## Moonbase through Ansible

In Jellyfin Dashboard → API Keys, create a key named `Ansible` (some versions
place API Keys under Advanced). Put the key in the existing root `.env`
placeholder `JELLYFIN_API_KEY`. This is a Jellyfin key, not the Seerr API key.

From `ansible/`:

```sh
set -a
. ../.env
set +a
ansible-playbook playbooks/jellyfin-plugins.yml --limit media1
```

This dedicated playbook calls the running Jellyfin API. It adds/enables the
Moonbase repository while preserving other repositories, installs a compatible
version only if absent, and restarts only the `jellyfin` container when required
to load the plugin. It preserves other plugin configuration while managing
`EnableSettingsSync=true`, `SeerrEnabled=true` and the Seerr LAN URL. Later runs
do not upgrade an already-installed plugin. If the plugin is disabled or failed
to load, resolve its status in Jellyfin before rerunning.

The key is read from the controller's exported root `.env`

Active downloads/imports can continue; Jellyfin playback and scans are briefly interrupted by its restart. 
Run a library scan afterward if a newly imported episode hasn't
appeared. No new automated test files are included.

Afterward, confirm Moonbase is active in Dashboard → Plugins

API references: [Jellyfin package API](https://github.com/jellyfin/jellyfin/blob/master/Jellyfin.Api/Controllers/PackageController.cs),
[plugin configuration API](https://github.com/jellyfin/jellyfin/blob/master/Jellyfin.Api/Controllers/PluginsController.cs),
[Moonbase configuration fields](https://github.com/Moonfin-Client/Plugin/blob/master/Jellyfin/backend/PluginConfiguration.cs).

Reference: [Jellyfin's official container instructions](https://jellyfin.org/docs/general/installation/container/).
