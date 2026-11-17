<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.17.2 |
| <a name="requirement_proxmox"></a> [proxmox](#requirement\_proxmox) | ~> 0.122.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_proxmox"></a> [proxmox](#provider\_proxmox) | 0.122.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [proxmox_download_file.debian](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/download_file) | resource |
| [proxmox_virtual_environment_vm.monitoring](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_vm) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_api_token"></a> [api\_token](#input\_api\_token) | Full Proxmox API token: USER@REALM!TOKENID=SECRET. | `string` | n/a | yes |
| <a name="input_cpu_cores"></a> [cpu\_cores](#input\_cpu\_cores) | Number of CPU cores. | `number` | n/a | yes |
| <a name="input_debian_os_checksum"></a> [debian\_os\_checksum](#input\_debian\_os\_checksum) | the checksum value to verify OS download | `string` | `"a733e7d49442a03e70d03e4eb5aaf3967f3efc69ef70952f9bb10fc1ee2c4876eb95956b5ad2d31350e5fada768feb651352535fb8cd1233f61998a5a7d2e93c"` | no |
| <a name="input_debian_os_file_name"></a> [debian\_os\_file\_name](#input\_debian\_os\_file\_name) | the name of the Debian cloud disk image filename | `string` | `"debian-13-generic-amd64-20260914-2601.qcow2"` | no |
| <a name="input_debian_os_url"></a> [debian\_os\_url](#input\_debian\_os\_url) | url link to Debian OS file | `string` | `"https://cloud.debian.org/images/cloud/trixie/20260914-2601/debian-13-generic-amd64-20260914-2601.qcow2"` | no |
| <a name="input_disk_datastore"></a> [disk\_datastore](#input\_disk\_datastore) | Proxmox storage for the VM disks. | `string` | n/a | yes |
| <a name="input_disk_size"></a> [disk\_size](#input\_disk\_size) | OS disk size in GiB. | `number` | n/a | yes |
| <a name="input_dns_servers"></a> [dns\_servers](#input\_dns\_servers) | DNS servers used by the guest. | `list(string)` | n/a | yes |
| <a name="input_endpoint"></a> [endpoint](#input\_endpoint) | Proxmox API endpoint | `string` | n/a | yes |
| <a name="input_ipv4_address"></a> [ipv4\_address](#input\_ipv4\_address) | Static IPv4 address with subnet prefix. | `string` | n/a | yes |
| <a name="input_ipv4_gateway"></a> [ipv4\_gateway](#input\_ipv4\_gateway) | IPv4 default gateway. | `string` | n/a | yes |
| <a name="input_memory"></a> [memory](#input\_memory) | Maximum VM memory in MiB. | `number` | n/a | yes |
| <a name="input_minimum_memory"></a> [minimum\_memory](#input\_minimum\_memory) | Minimum VM memory when ballooning. | `number` | n/a | yes |
| <a name="input_network_bridge"></a> [network\_bridge](#input\_network\_bridge) | Proxmox bridge for the VM network adapter. | `string` | n/a | yes |
| <a name="input_node_name"></a> [node\_name](#input\_node\_name) | Proxmox node hosting the VM. | `string` | n/a | yes |
| <a name="input_ssh_public_key_path"></a> [ssh\_public\_key\_path](#input\_ssh\_public\_key\_path) | Path to the public key authorized for guest SSH access. | `string` | n/a | yes |
| <a name="input_username"></a> [username](#input\_username) | Username for VM login | `string` | n/a | yes |
| <a name="input_vm_id"></a> [vm\_id](#input\_vm\_id) | Unique Proxmox VM ID. | `number` | n/a | yes |
| <a name="input_vm_name"></a> [vm\_name](#input\_vm\_name) | VM name and guest hostname. | `string` | n/a | yes |

## Outputs

No outputs.
<!-- END_TF_DOCS -->