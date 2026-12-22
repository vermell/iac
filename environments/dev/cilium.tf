
locals {
  # Carves out the last /24 of your subnet (e.g., 172.18.255.0/24 if kind_subnet is /16)
  lb_pool_cidr = cidrsubnet(var.kind_subnet, 8, 255)
  # Picks .200 from that pool for Cilium Ingress (e.g., 172.18.255.200)
  mgmt_ingress_ip = cidrhost(local.lb_pool_cidr, 200)
}

resource "cilium" "default" {
  depends_on = [kind_cluster.mgmt_cluster]

  set = [
    "ipam.mode=kubernetes",
    "ipam.operator.replicas=1",
    "routingMode=tunnel",
    "tunnelProtocol=vxlan",
  ]
  values = yamlencode({
    k8sServiceHost       = "${kind_cluster.mgmt_cluster.name}-control-plane"
    k8sServicePort       = 6443
    kubeProxyReplacement = true

    ipam = {
      mode = "kubernetes"
    }
    bpf = {
      masquerade = false
    }
    encryption = {
      strictMode = {
        enabled = false
      }
    }
    devices = "eth0"
    l2announcements = {
      enabled = true
    }
    k8sClientRateLimit = {
      qps   = 50
      burst = 100
    }
    ingressController = {
      enabled          = true
      default          = true
      loadbalancerMode = "shared"
      service = {
        annotations = {
          "lbipam.cilium.io/ips" = local.mgmt_ingress_ip
        }
      }
    }
    envoy = {
      securityContext = {
        privileged = true
      }
    }
    operator = {
      replicas = 1
    }
  })

  version = "1.20.6"
  wait    = true
}

resource "kubectl_manifest" "cilium_ip_pool" {
  depends_on = [cilium.default]
  yaml_body = yamlencode({
    apiVersion = "cilium.io/v2alpha1"
    kind       = "CiliumLoadBalancerIPPool"
    metadata = {
      name = "kind-pool"
    }
    spec = {
      blocks = [
        { cidr = local.lb_pool_cidr }
      ]
    }
  })
}

resource "kubectl_manifest" "cilium_l2_policy" {
  depends_on = [cilium.default]

  yaml_body = yamlencode({
    apiVersion = "cilium.io/v2alpha1"
    kind       = "CiliumL2AnnouncementPolicy"
    metadata = {
      name = "kind-l2-policy"
    }
    spec = {
      nodeSelector    = {}
      interfaces      = ["eth0"]
      externalIPs     = true
      loadBalancerIPs = true
    }
  })
}

output "ingress_ip" {
  value = local.mgmt_ingress_ip
}
