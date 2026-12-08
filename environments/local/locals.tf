locals {
  controlplane_ip = cidrhost(var.network_cidr, 10)

  cluster_endpoint = "https://${local.controlplane_ip}:6443"

  nodes = merge(
    {
      "${var.cluster_name}-cp-01" = {
        type   = "controlplane"
        ip     = local.controlplane_ip
        memory = 4096
      }
    },
    {
      for i in range(var.worker_count) :
      format("%s-worker-%02d", var.cluster_name, i + 1) => {
        type   = "worker"
        ip     = cidrhost(var.network_cidr, 21 + i)
        memory = 2048
      }
    }
  )
}
