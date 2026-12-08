resource "talos_machine_secrets" "this" {
  talos_version = var.talos_version
}

data "talos_machine_configuration" "node" {
  for_each = local.nodes

  cluster_name       = var.cluster_name
  cluster_endpoint   = local.cluster_endpoint
  machine_type       = each.value.type
  machine_secrets    = talos_machine_secrets.this.machine_secrets
  talos_version      = var.talos_version
  kubernetes_version = var.kubernetes_version
}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration

  endpoints = [
    local.controlplane_ip
  ]

  nodes = [
    for node in local.nodes : node.ip
  ]
}

resource "talos_machine_configuration_apply" "node" {
  for_each = local.nodes

  depends_on = [
    docker_container.node
  ]

  client_configuration = (
    talos_machine_secrets.this.client_configuration
  )

  machine_configuration_input = (
    data.talos_machine_configuration.node[each.key].machine_configuration
  )

  node     = each.value.ip
  endpoint = each.value.ip

  config_patches = concat(
    [
      yamlencode({
        machine = {
          network = {
            hostname = each.key
          }
        }
      })
    ],
    each.value.type == "controlplane" ? [
      yamlencode({
        cluster = {
          allowSchedulingOnControlPlanes = var.allow_scheduling_on_controlplane
        }
      })
    ] : []
  )
}

resource "talos_machine_bootstrap" "this" {
  depends_on = [
    talos_machine_configuration_apply.node
  ]

  client_configuration = (
    talos_machine_secrets.this.client_configuration
  )

  node     = local.controlplane_ip
  endpoint = local.controlplane_ip
}

resource "talos_cluster_kubeconfig" "this" {
  depends_on = [
    talos_machine_bootstrap.this
  ]

  client_configuration = (
    talos_machine_secrets.this.client_configuration
  )

  node     = local.controlplane_ip
  endpoint = local.controlplane_ip
}
