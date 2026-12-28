# Jellystat configuration

The project is intended for `/opt/jellystat` on media1 host:

| Host path | Container path | Purpose |
| --- | --- | --- |
| `/opt/jellystat/postgres` (root env setting) | `/var/lib/postgresql` | PostgreSQL 18 versioned database storage |
| Docker named volume `jellystat-backups` (project-prefixed) | `/app/backups` | Jellystat's backup files; Docker creates the volume |

The database port is internal only. Jellystat publishes
`server_ip:3000` → container port `8080`, using `MEDIA_BIND_IP` from the root
environment. No media mount, VPN or GPU access is required. During the app's
setup wizard, connect Jellyfin using `http://server_ip:8096`, not localhost.

## Root environment

Keep the existing root `.env` as the private source. Do not create a second
developer-maintained `.env` inside this role. Set these existing keys locally:

```dotenv
# MEDIA_BIND_IP is already shared with your other media applications.
MEDIA_BIND_IP=server_ip
JELLYSTAT_DB_USERNAME=jellystat
JELLYSTAT_DB_PASSWORD='your-dedicated-database-password'
JELLYSTAT_DB_NAME=jellystat
JELLYSTAT_DB_DATA_LOCATION=/opt/jellystat/postgres
JWT_KEY='your-random-key-at-least-32-characters'
```

There is no `env_file: .env` in the service. Compose still reads environment
values for `${...}` substitution; only explicit `environment:` keys reach each
container. Fill in the database password and JWT_KEY before deployment; the
current Compose file does not reject every empty credential during validation.

The role creates the project and PostgreSQL parent directories, copies Compose,
and renders these settings plus hardcoded `TZ=Europe/London` into
`/opt/jellystat/.env` (root-owned, 0600). PostgreSQL's image initializes its own
versioned data directory and manages its internal permissions. Do not force the
media UID/GID onto PostgreSQL data. Existing private root values are not changed.

## Docker-compose

For a local configuration check from the repo's `ansible/` directory on a
machine with Docker Compose installed:

```sh
docker compose --env-file ../.env -f roles/jellystat/files/docker-compose.yml config
```

This only validates configuration.


## Deploy with Ansible

From `ansible/`:

```sh
set -a
. ../.env
set +a
ansible-playbook playbooks/media1.yml --limit media1 --tags jellystat
```

This starts Jellystat and PostgreSQL and waits for their health checks.

The inital Jellystat setup is automated by the `configure.yml` tasks:
- Takes admin login from env file
- Connects to jellyfin server

Jellystat v2 exposes APIs for initial account creation, login and server configuration, which are used by `configure.yml` to automate the wizard using standard Ansible uri tasks.

On media1 host, check:

```sh
sudo docker compose --project-directory /opt/jellystat ps
```


## References 

- [Jellystat v2 Compose](https://github.com/JellyStat/Jellystat/blob/main/docker-compose.yml)
- [environment example](https://github.com/JellyStat/Jellystat/blob/main/.env.example).
- [authentication controller](https://github.com/JellyStat/JellyStat-API-Core/blob/main/Controllers/AuthController.cs)
- [server configuration controller](https://github.com/JellyStat/JellyStat-API-Core/blob/main/Controllers/ApiController.cs)
