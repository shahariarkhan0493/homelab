Install dependencies:
`ansible-galaxy collection list community.docker`

Run the following commands to check:
`ansible-inventory --host infra1`

`ansible infra1 -m ansible.builtin.ping`
## Grafana SMART email

Set these variables in the Git-ignored Ansible .env file. Use a Brevo SMTP key for the password.

```dotenv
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
  . ./.env
  set +a
  ansible-playbook playbooks/infra1.yml --tags grafana
)
```

Only Grafana settings go to the remote Compose environment. Ansible mounts the password separately as a read-only file. Rerun after rotating the key.
