variable "endpoint" {
  description = "Proxmox API endpoint"
  type        = string
}

variable "node_name" {
  description = "Proxmox node hosting the VM."
  type        = string
}

variable "vm_id" {
  description = "Unique Proxmox VM ID."
  type        = number
}

variable "vm_name" {
  description = "VM name and guest hostname."
  type        = string
}

variable "cpu_cores" {
  description = "Number of CPU cores."
  type        = number
}

variable "memory" {
  description = "Maximum VM memory in MiB."
  type        = number
}

variable "minimum_memory" {
  description = "Minimum VM memory when ballooning."
  type        = number
}

variable "disk_size" {
  description = "OS disk size in GiB."
  type        = number
}

variable "disk_datastore" {
  description = "Proxmox storage for the VM disks."
  type        = string
}

variable "network_bridge" {
  description = "Proxmox bridge for the VM network adapter."
  type        = string
}

variable "ipv4_address" {
  description = "Static IPv4 address with subnet prefix."
  type        = string
}

variable "ipv4_gateway" {
  description = "IPv4 default gateway."
  type        = string
}

variable "dns_servers" {
  description = "DNS servers used by the guest."
  type        = list(string)
}

variable "ssh_public_key_path" {
  description = "Path to the public key authorized for guest SSH access."
  type        = string
}