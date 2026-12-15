terraform {
  required_providers {
    yandex = { source = "yandex-cloud/yandex" }
  }
}

provider "yandex" {
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = "ru-central1-a"
}

variable "cloud_id" { type = string }
variable "folder_id" { type = string }
variable "ssh_public_key" { type = string }
variable "admin_cidr" { type = string }

resource "yandex_vpc_network" "hw4" { name = "hw4-network" }

resource "yandex_vpc_subnet" "hw4" {
  name             = "hw4-subnet-a"
  zone             = "ru-central1-a"
  network_id       = yandex_vpc_network.hw4.id
  v4_cidr_blocks   = ["10.44.0.0/24"]
}

resource "yandex_vpc_security_group" "admin" {
  name       = "hw4-admin"
  network_id = yandex_vpc_network.hw4.id
  ingress {
    protocol = "TCP"
    port = 22
    v4_cidr_blocks = [var.admin_cidr]
    description = "SSH from administrator only"
  }
  egress {
    protocol = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

data "yandex_compute_image" "ubuntu" { family = "ubuntu-2404-lts" }

resource "yandex_compute_instance" "admin" {
  name = "hw4-admin"
  hostname = "hw4-admin"
  platform_id = "standard-v3"
  resources {
    cores = 2
    memory = 1
    core_fraction = 20
  }
  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size = 10
      type = "network-hdd"
    }
  }
  network_interface {
    subnet_id = yandex_vpc_subnet.hw4.id
    nat = true
    security_group_ids = [yandex_vpc_security_group.admin.id]
  }
  metadata = { ssh-keys = "ubuntu:${var.ssh_public_key}" }
  timeouts { create = "15m" }
}

output "admin_public_ip" { value = yandex_compute_instance.admin.network_interface[0].nat_ip_address }
output "admin_private_ip" { value = yandex_compute_instance.admin.network_interface[0].ip_address }
