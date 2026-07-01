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

  dhcp {
    enabled = true
  }

  dns {
    enabled    = true
    local_only = true
  }
}

# Volumes cloned from base images
resource "libvirt_volume" "win_os_disk" {
  name           = "win2025_ad.qcow2"
  pool           = "homelibvirt_pool"
  base_volume_id = pathexpand("/home/libvirt/images/win2025-base.qcow2")
}

resource "libvirt_volume" "deb_os_disk" {
  # name           = "deb13_client.qcow2"
  name           = "deb13_client_old.qcow2"
  pool           = "homelibvirt_pool"
  base_volume_id = pathexpand("/home/libvirt/images/debian-13-generic-amd64-20260623-2518.qcow2")

  size = 16106127360
}

# Cloud-init to automatically configure Debian boot
resource "libvirt_cloudinit_disk" "commoninit" {
  name           = "commoninit.iso"
  user_data      = <<EOF
#cloud-config
package_update: true
package_upgrade: true
runcmd:
  - echo "lightdm shared/default-x-display-manager select lightdm" | debconf-set-selections
  - apt-get update
  - apt-get install -y xfce4 xfce4-goodies lightdm xorg
  - systemctl enable lightdm
  - systemctl start lightdm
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
runcmd:
  - systemctl enable lightdm
  - systemctl start lightdm
EOF
  network_config = <<EOF
version: 2
ethernets:
  ens3:
    dhcp4: true
    nameservers:
      addresses: [8.8.8.8, 1.1.1.1]
EOF
}

# Windows Server Virtual Machine Definition (Future Domain Controller)
# resource "libvirt_domain" "win_server" {
#   name   = "WinServer2025-AD"
#   memory = "8192"
#   vcpu   = 4
#
#
#   network_interface {
#     network_id = libvirt_network.lab_network.id
#     addresses  = ["192.168.100.10"] # Static IP for DNS/AD
#   }
#
#   disk { volume_id = libvirt_volume.win_os_disk.id }
# }

# Linux Virtual Machine Definition (Client)
resource "libvirt_domain" "deb_client" {
  name   = "Debian13-Client"
  memory = "8192"
  vcpu   = 4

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
