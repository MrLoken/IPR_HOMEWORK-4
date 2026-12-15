resource "yandex_vpc_security_group" "lb" {
  name = "hw4-lb"
  network_id = yandex_vpc_network.hw4.id
  ingress {
    protocol = "TCP"
    port = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    protocol = "TCP"
    port = 30080
    predefined_target = "loadbalancer_healthchecks"
  }
  egress {
    protocol = "ANY"
    v4_cidr_blocks = ["10.44.0.0/24"]
  }
}

resource "yandex_vpc_security_group" "web" {
  name = "hw4-web"
  network_id = yandex_vpc_network.hw4.id
  ingress {
    protocol = "TCP"
    port = 8080
    security_group_id = yandex_vpc_security_group.lb.id
    description = "Application access only from ALB"
  }
  ingress {
    protocol = "TCP"
    port = 22
    security_group_id = yandex_vpc_security_group.admin.id
    description = "SSH through admin VM"
  }
  egress {
    protocol = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}
