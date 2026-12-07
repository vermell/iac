resource "docker_network" "talos_net" {
  name = "talos-docker-net"
  ipam_config {
    subnet  = "10.5.0.0/24"
    gateway = "10.5.0.1"
  }
}

resource "docker_image" "talos" {
  name         = "ghcr.io/siderolabs/talos:v1.12.6" # Stable release; swap tag if needed
  keep_locally = true
}

locals {
  nodes = {
    cp     = { ip = "10.5.0.2", ports = [6443, 50000] }
    worker = { ip = "10.5.0.3", ports = [] }
  }
}

resource "docker_container" "nodes" {
  for_each = local.nodes

  name         = "talos-${each.key}"
  hostname     = "talos-${each.key}"
  image        = docker_image.talos.image_id
  privileged   = true
  env          = ["PLATFORM=container"]

  tmpfs = {
    "/run"    = ""
    "/system" = ""
    "/tmp"    = ""
  }

  dynamic "ports" {
    for_each = each.value.ports
    content {
      ip       = "127.0.0.1"
      internal = ports.value
      external = ports.value
    }
  }

  networks_advanced {
    name         = docker_network.talos_net.name
    ipv4_address = each.value.ip
  }
}
