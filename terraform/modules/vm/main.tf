locals {
  settings = merge(
    var.defaults,
    {
      for key, value in var.config :
      key => value if value != null
    }
  )
}

resource "proxmox_virtual_environment_vm" "vm" {
  name        = local.settings.hostname
  node_name   = local.settings.node_name
  vm_id       = local.settings.vm_id
  description = local.settings.description

  started = local.settings.started
  on_boot = local.settings.on_boot

  boot_order    = ["scsi0"]
  scsi_hardware = "virtio-scsi-single"

  cpu {
    cores   = local.settings.cpu_cores
    sockets = 1
    type    = local.settings.cpu_type
  }

  memory {
    dedicated = local.settings.memory_mb
    floating  = local.settings.minimum_memory_mb
  }

  disk {
    datastore_id = local.settings.disk_datastore
    interface    = "scsi0"
    size         = local.settings.disk_size_gb
    import_from  = var.image_id

    discard  = "on"
    iothread = true
  }

  network_device {
    bridge   = local.settings.network_bridge
    model    = "virtio"
    firewall = true
  }

  operating_system {
    type = "l26"
  }

  initialization {
    datastore_id = local.settings.disk_datastore

    dns {
      domain  = local.settings.dns_domain
      servers = local.settings.dns_servers
    }

    ip_config {
      ipv4 {
        address = local.settings.ipv4_address
        gateway = local.settings.ipv4_gateway
      }
    }

    user_account {
      username = local.settings.username
      # Using var.config.password here because local.settings expression filters out null values, password is optional
      password = var.config.password
      keys = [
        trimspace(file(pathexpand(local.settings.ssh_public_key_path)))
      ]
    }
  }

  agent {
    enabled = var.config.guest_agent_enabled

    wait_for_ip {
      disabled = !local.settings.wait_for_guest_ip
    }
  }

  bios    = var.config.bios
  machine = var.config.machine

  # Named Proxmox mappings work with the existing API-token provider.
  dynamic "hostpci" {
    for_each = var.config.pci_devices

    content {
      device  = hostpci.value.device
      mapping = hostpci.value.mapping
      pcie    = hostpci.value.pcie
      rombar  = hostpci.value.rombar
      xvga    = hostpci.value.xvga
    }
  }

  dynamic "efi_disk" {
    for_each = var.config.bios == "ovmf" ? [1] : []

    content {
      datastore_id      = local.settings.disk_datastore
      type              = "4m"
      pre_enrolled_keys = false
    }
  }

  serial_device {}
}
