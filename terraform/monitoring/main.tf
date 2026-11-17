# For installing Debian from a cloud image
resource "proxmox_download_file" "debian" {
  node_name    = var.node_name
  datastore_id = "local"
  content_type = "import"

  url       = var.debian_os_url
  file_name = var.debian_os_file_name

  checksum_algorithm = "sha512"
  checksum           = var.debian_os_checksum
}

# resource "proxmox_virtual_environment_vm" "vm" {


# }