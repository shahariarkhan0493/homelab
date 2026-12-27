variable "endpoint" {
  description = "Proxmox API endpoint"
  type        = string
}

variable "api_token" {
  description = "Full Proxmox API token: USER@REALM!TOKENID=SECRET."
  type        = string
  sensitive   = true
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

# Downloads and manages shared OS images. The modules import supplied image into VM disk
variable "debian_os_url" {
  description = "url link to Debian OS file"
  type        = string
  default     = "https://cloud.debian.org/images/cloud/trixie/20260914-2601/debian-13-generic-amd64-20260914-2601.qcow2"
}

variable "debian_os_file_name" {
  description = "the name of the Debian cloud disk image filename"
  type        = string
  default     = "debian-13-generic-amd64-20260914-2601.qcow2"
}

variable "debian_os_checksum" {
  description = "the checksum value to verify OS download"
  type        = string
  default     = "a733e7d49442a03e70d03e4eb5aaf3967f3efc69ef70952f9bb10fc1ee2c4876eb95956b5ad2d31350e5fada768feb651352535fb8cd1233f61998a5a7d2e93c"
}

# At the terraform directory, this accepts a map of vm configurations; 
# each module instance accepts one configuration
variable "vms" {
  description = "VM definitions indexed by stable logical names."

  type = map(object({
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
  }))

  validation {
    condition = length(distinct([
      for vm in values(var.vms) : vm.vm_id
    ])) == length(var.vms)

    error_message = "Each VM must have a unique vm_id."
  }
}
