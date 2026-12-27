# The module groups the VM’s settings into one config object
# This allows one configuration entry per vm
# optional(type, default value) applies to an attribute inside an object.

variable "config" {
  description = "Configuration for one VM."

  type = object({
    vm_id        = number
    hostname     = string
    ipv4_address = string

    description       = optional(string, "Deployed by Terraform")
    cpu_cores         = optional(number, 2)
    cpu_type          = optional(string, "host")
    memory_mb         = optional(number, 2048)
    minimum_memory_mb = optional(number, 0)
    disk_size_gb      = optional(number, 20)
    started           = optional(bool, true)
    on_boot           = optional(bool, true)
    wait_for_guest_ip = optional(bool, false)

    disk_datastore      = optional(string)
    network_bridge      = optional(string)
    ipv4_gateway        = optional(string)
    dns_servers         = optional(list(string))
    dns_domain          = optional(string)
    username            = optional(string)
    password            = optional(string)
    ssh_public_key_path = optional(string)

    bios                = optional(string)
    machine             = optional(string)
    guest_agent_enabled = optional(bool, false)
    pci_devices = optional(list(object({
      device  = string
      mapping = string
      pcie    = optional(bool, true)
      rombar  = optional(bool, false)
      xvga    = optional(bool, false)
    })), [])
  })

  validation {
    condition = (
      var.config.minimum_memory_mb >= 0 &&
      var.config.minimum_memory_mb <= var.config.memory_mb
    )
    error_message = "Minimum memory must be between zero and maximum memory."
  }
}

variable "defaults" {
  description = "Shared settings."

  type = object({
    node_name           = string
    disk_datastore      = string
    network_bridge      = string
    ipv4_gateway        = string
    dns_servers         = list(string)
    dns_domain          = optional(string, "home.arpa")
    username            = string
    ssh_public_key_path = string
  })
}

variable "image_id" {
  description = "Proxmox image identifier accessible on the target node."
  type        = string
}
