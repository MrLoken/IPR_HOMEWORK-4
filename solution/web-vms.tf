resource "yandex_compute_instance" "web" {
  count = 2
  name = "hw4-web-${count.index + 1}"
  hostname = "hw4-web-${count.index + 1}"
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
      type = count.index == 0 ? "network-hdd" : "network-ssd"
    }
  }
  network_interface {
    subnet_id = yandex_vpc_subnet.hw4.id
    nat = false
    security_group_ids = [yandex_vpc_security_group.web.id]
  }
  metadata = {
    ssh-keys = "ubuntu:${var.ssh_public_key}"
    user-data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      server = base64encode(file("${path.module}/server.py"))
      service = base64encode(file("${path.module}/hw4-web.service"))
    })
  }
  timeouts { create = "15m" }
}

output "web_private_ips" {
  value = yandex_compute_instance.web[*].network_interface[0].ip_address
}
