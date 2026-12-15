resource "yandex_alb_target_group" "web" {
  name = "hw4-targets"
  dynamic "target" {
    for_each = yandex_compute_instance.web
    content {
      subnet_id = yandex_vpc_subnet.hw4.id
      ip_address = target.value.network_interface[0].ip_address
    }
  }
}
resource "yandex_alb_virtual_host" "web" {
  name = "hw4-host"
  http_router_id = yandex_alb_http_router.web.id
  route {
    name = "all"
    http_route {
      http_route_action {
        backend_group_id = yandex_alb_backend_group.web.id
        timeout = "3s"
      }
    }
  }
}

resource "yandex_alb_backend_group" "web" {
  name = "hw4-backends"
  http_backend {
    name = "web"
    weight = 1
    port = 8080
    target_group_ids = [yandex_alb_target_group.web.id]
    healthcheck {
      timeout = "1s"
      interval = "2s"
      healthy_threshold = 2
      unhealthy_threshold = 2
      http_healthcheck { path = "/health" }
    }
  }
}

resource "yandex_alb_http_router" "web" { name = "hw4-router" }



resource "yandex_alb_load_balancer" "web" {
  name = "hw4-lb"
  network_id = yandex_vpc_network.hw4.id
  security_group_ids = [yandex_vpc_security_group.lb.id]
  allocation_policy {
    location {
      zone_id = "ru-central1-a"
      subnet_id = yandex_vpc_subnet.hw4.id
    }
  }
  listener {
    name = "http"
    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [80]
    }
    http {
      handler {
        http_router_id = yandex_alb_http_router.web.id
      }
    }
  }
  depends_on = [yandex_alb_virtual_host.web]
}

output "lb_public_ip" {
  value = yandex_alb_load_balancer.web.listener[0].endpoint[0].address[0].external_ipv4_address[0].address
}
