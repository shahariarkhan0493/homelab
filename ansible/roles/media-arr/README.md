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