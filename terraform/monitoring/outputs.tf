output "vm_ip_address" {
  description = "Configured IPv4 address of the monitoring VM."
  value       = split("/", var.ipv4_address)[0]
}

output "vm_id" {
  description = "Proxmox VM ID."
  value       = proxmox_virtual_environment_vm.monitoring.vm_id
}

output "vm_hostname" {
  description = "VM name used as the hostname during cloud-init."
  value       = proxmox_virtual_environment_vm.monitoring.name
}