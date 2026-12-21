resource "docker_network" "kind" {
  name   = "kind"
  driver = "bridge"

  ipam_config {
    subnet  = var.kind_subnet
    gateway = cidrhost(var.kind_subnet, 1)
  }

  options = {
    "com.docker.network.bridge.enable_ip_masquerade" = "true"
  }
}

resource "kind_cluster" "mgmt_cluster" {
  name           = "mgmt-cluster"
  node_image     = "kindest/node:v1.31.0"
  wait_for_ready = false

  depends_on = [docker_network.kind]

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    networking {
      disable_default_cni = true
      kube_proxy_mode     = "none"
    }

    node {
      role = "control-plane"
      kubeadm_config_patches = [
        <<-EOT
        kind: ClusterConfiguration
        apiServer:
          extraArgs:
            enable-admission-plugins: NodeRestriction
        EOT
      ]
      extra_port_mappings {
        container_port = 30080
        host_port      = 8080
        listen_address = "127.0.0.1"
      }
    }
  }
}
