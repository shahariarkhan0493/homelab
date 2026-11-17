variable "endpoint" {
  description = "Proxmox API endpoint"
  type        = string
}

variable "node_name" {
  description = "Proxmox node hosting the VM."
  type        = string
}

variable "api_token" {
  description = "Full Proxmox API token: USER@REALM!TOKENID=SECRET."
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

variable "ssh_public_key_path" {
  description = "Path to the public key authorized for guest SSH access."
  type        = string
}

variable "username" {
  description = "Username for VM login"
  type        = string
}