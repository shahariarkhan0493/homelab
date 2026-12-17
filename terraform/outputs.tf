output "vms" {
  description = "VM identities and configured IPv4 addresses."

  value = {
    for key, vm in module.vms : key => {
      vm_id      = vm.vm_id
      hostname   = vm.hostname
      ip_address = vm.configured_ipv4_address
    }
  }
}