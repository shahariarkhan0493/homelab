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

resource "proxmox_virtual_environment_vm" "monitoring" {
  name      = var.vm_name
  node_name = var.node_name
  vm_id     = var.vm_id

  description = "Monitoring VM deployed by Terraform"

  started = true
  on_boot = true

  boot_order    = ["scsi0"]
  scsi_hardware = "virtio-scsi-single"

  cpu {
    cores   = var.cpu_cores
    sockets = 1
    type    = "host"
  }

  memory {
    dedicated = var.memory
    floating  = var.minimum_memory
  }

  disk {
    datastore_id = var.disk_datastore
    interface    = "scsi0"
    size         = var.disk_size
    import_from  = proxmox_download_file.debian.id

    discard  = "on"
    iothread = true
  }

  network_device {
    bridge   = var.network_bridge
    model    = "virtio"
    firewall = true
  }

  operating_system {
    type = "l26"
  }

  initialization {
    datastore_id = var.disk_datastore

    dns {
      domain  = "home.arpa"
      servers = var.dns_servers
    }

    ip_config {
      ipv4 {
        address = var.ipv4_address
        gateway = var.ipv4_gateway
      }
    }

    user_account {
      username = var.username
      keys = [
        trimspace(file(pathexpand(var.ssh_public_key_path)))
      ]
    }
  }

  agent {
    enabled = true

    wait_for_ip {
      disabled = true
    }
  }

  serial_device {}
}