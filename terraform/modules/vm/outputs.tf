output "vm_id" {
  description = "Proxmox VM ID."
  value       = proxmox_virtual_environment_vm.vm.vm_id
}

output "hostname" {
  description = "Configured VM name and initial guest hostname."
  value       = proxmox_virtual_environment_vm.vm.name
}

output "configured_ipv4_address" {
  description = "Configured IPv4 address without the subnet prefix."
  value       = split("/", var.config.ipv4_address)[0]
}

output "reported_ipv4_addresses" {
  description = "Guest-agent IPv4 addresses grouped by interface."
  value       = proxmox_virtual_environment_vm.vm.ipv4_addresses
}