terraform {
  required_providers {
    libvirt = {
      source = "dmacvicar/libvirt"
      version = "~> 0.7.6"
    }
  }
}

provider "libvirt" {
  uri = "qemu:///system"
}

# Create Network
resource "libvirt_network" "lab_network" {
  name      = "virtual_network"
  mode      = "nat"
  domain    = "company.local"
  addresses = ["192.168.100.0/24"]
}

# Volumes cloned from base images
resource "libvirt_volume" "win_os_disk" {
  name           = "win2025_ad.qcow2"
  pool           = "homelibvirt_pool"
  base_volume_id = pathexpand("/home/libvirt/images/win2025-base.qcow2")
}

resource "libvirt_volume" "deb_os_disk" {
  name           = "deb13_client.qcow2"
  pool           = "homelibvirt_pool"
  base_volume_id = pathexpand("/home/libvirt/images/debian-13-generic-amd64-20260623-2518.qcow2")
}

# Cloud-init to automatically configure Debian boot
resource "libvirt_cloudinit_disk" "commoninit" {
  name           = "commoninit.iso"
  user_data      = <<EOF
#cloud-config
users:
  - name: admin
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_pwauth: true
    ssh_authorized_keys:
      - ${file(pathexpand("~/.ssh/id_ed25519.pub"))}
chpasswd:
  list: |
    admin:Debpass0
  expire: False
EOF
  network_config = <<EOF
version: 2
ethernets:
  ens3:
    dhcp4: true
EOF
}

# Windows Server Virtual Machine Definition (Future Domain Controller)
resource "libvirt_domain" "win_server" {
  name   = "WinServer2025-AD"
  memory = "4096"
  vcpu   = 2

  network_interface {
    network_id = libvirt_network.lab_network.id
    addresses  = ["192.168.100.10"] # Static IP for DNS/AD
  }

  disk { volume_id = libvirt_volume.win_os_disk.id }

  graphics {
    type        = "spice"
    listen_type = "address"
    autoport    = true
  }

  xml {
    xslt = <<EOF
<?xml version="1.0" ?>
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output omit-xml-declaration="yes" indent="yes"/>
  
  <xsl:template match="node()|@*">
    <xsl:copy>
      <xsl:apply-templates select="node()|@*"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="target[@dev='vda']">
    <target dev="sda" bus="sata"/>
  </xsl:template>
</xsl:stylesheet>
EOF
  }
}

# Linux Virtual Machine Definition (Client)
resource "libvirt_domain" "deb_client" {
  name   = "Debian13-Client"
  memory = "2048"
  vcpu   = 1

  network_interface {
    network_id = libvirt_network.lab_network.id
    wait_for_lease = true
  }

  disk { volume_id = libvirt_volume.deb_os_disk.id }
  cloudinit = libvirt_cloudinit_disk.commoninit.id

  graphics {
    type        = "spice"
    listen_type = "address"
    autoport    = true
  }
}

# Generate Ansible inventory dynamically using the template
resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/inventory.tftpl", {
    # Captures the first IP assigned to the first network interface of Debian
    debian_ip = try(libvirt_domain.deb_client.network_interface[0].addresses[0], "127.0.0.1")
  })
  filename = "${path.module}/inventory.yml"
}
