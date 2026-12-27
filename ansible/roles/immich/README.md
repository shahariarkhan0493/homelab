# Useful Ansible commands in terminal

Check running containers:
```sh
ansible immich --become -m ansible.builtin.command -a "docker ps"
```

Verify NFS:
```sh
ansible immich -m ansible.builtin.command -a "findmnt /mnt/immich"
ansible immich -m ansible.builtin.command -a "df -h /mnt/immich"
```

Reboot host:
```sh
ansible immich --become -m ansible.builtin.reboot -a "reboot_timeout=300 post_reboot_delay=15"
```

Verify Immich endpoint"
```sh
ansible immich -m ansible.builtin.uri -a "url=http://127.0.0.1:2283/api/server/ping return_content=true"
```


## Deployment environment

Load the single repository-root `.env` from `ansible/` using
`set -a; . ../.env; set +a`. The role renders only Immich settings into
`/opt/immich/.env`, owned by root with mode 0600. Keep existing database
credentials unchanged when migrating.
