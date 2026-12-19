Install dependencies:
`ansible-galaxy collection list community.docker`

Run the following commands to check:
`ansible-inventory --host infra1`

`ansible infra1 -m ansible.builtin.ping`