# Download one Debian image for the VMs to share.
resource "proxmox_download_file" "debian" {
  node_name    = var.defaults.node_name
  datastore_id = "local"
  content_type = "import"

  url                = var.debian_os_url
  file_name          = var.debian_os_file_name
  checksum_algorithm = "sha512"
  checksum           = var.debian_os_checksum
}

# Create one VM module instance per entry in var.vms.
module "vms" {
  source   = "./modules/vm"
  for_each = var.vms

  config   = each.value
  defaults = var.defaults
  image_id = proxmox_download_file.debian.id
}