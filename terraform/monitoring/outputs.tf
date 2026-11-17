output "vm_ip_address" {
  description = "IPv4 address reported by the guest agent for eth0."

  value = try(
    proxmox_virtual_environment_vm.monitoring.ipv4_addresses[
      index(
        proxmox_virtual_environment_vm.monitoring.network_interface_names,
        "eth0"
      )
    ][0],
    null
  )
}

output "vm_id" {
  description = "Proxmox VM ID."
  value       = proxmox_virtual_environment_vm.monitoring.vm_id
}

output "vm_hostname" {
  description = "VM name used as the hostname during cloud-init."
  value       = proxmox_virtual_environment_vm.monitoring.name
}