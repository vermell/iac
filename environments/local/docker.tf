resource "docker_network" "talos" {
  name   = var.cluster_name
  driver = "bridge"

  ipam_config {
    subnet  = var.network_cidr
    gateway = cidrhost(var.network_cidr, 1)
  }
}

resource "docker_image" "talos" {
  name         = "ghcr.io/siderolabs/talos:${var.talos_version}"
  keep_locally = true
}

resource "docker_volume" "state" {
  for_each = local.nodes

  name = "${each.key}-state"
}

resource "docker_volume" "data" {
  for_each = local.nodes

  name = "${each.key}-data"
}

resource "docker_container" "node" {
  for_each = local.nodes

  name     = each.key
  hostname = each.key
  image    = docker_image.talos.image_id

  privileged    = true
  cgroupns_mode = "private"
  init          = false

  memory      = each.value.memory
  memory_swap = each.value.memory

  restart = "no"

  env = [
    "PLATFORM=container"
  ]

  networks_advanced {
    name         = docker_network.talos.name
    ipv4_address = each.value.ip
  }

  tmpfs = {
    "/run"                    = "rw"
    "/tmp"                    = "rw"
    "/system"                 = "rw"
    "/etc/cni"                = "rw"
    "/etc/kubernetes"         = "rw"
    "/usr/libexec/kubernetes" = "rw"
  }

  mounts {
    type   = "volume"
    source = docker_volume.state[each.key].name
    target = "/system/state"
  }

  mounts {
    type   = "volume"
    source = docker_volume.data[each.key].name
    target = "/var"
  }

  mounts {
    type      = "bind"
    source    = "/lib/modules"
    target    = "/lib/modules"
    read_only = true
  }
}
