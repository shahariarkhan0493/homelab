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
ansible/roles/media-arr/files/.env