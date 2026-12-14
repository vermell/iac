resource "kind_cluster" "capi_mgmt" {
  name           = "capi-argo-mgmt-cluster"
  node_image     = "kindest/node:v1.31.0"
  wait_for_ready = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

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

# 2. Cluster API Operator Komponenten
resource "kubernetes_namespace" "capi_operator" {
  depends_on = [kind_cluster.capi_mgmt]
  metadata { name = "capi-operator-system" }
}

resource "helm_release" "capi_operator" {
  name       = "capi-operator"
  repository = "https://kubernetes-sigs.github.io/cluster-api-operator"
  chart      = "cluster-api-operator"
  version    = "0.30.1" # Aktuelle stabile Version des Operators
  namespace  = kubernetes_namespace.capi_operator.metadata[0].name

  depends_on = [helm_release.cert_manager]
  # Der Operator benötigt die genauen Pfade zu den Sub-Objekten für die Komponenten:
  set {
    name  = "core.cluster-api.version"
    value = "v1.14.0"
  }

  set {
    name  = "bootstrap.kubeadm.version"
    value = "v1.14.0"
  }

  set {
    name  = "controlPlane.kubeadm.version"
    value = "v1.14.0"
  }

  set {
    name  = "infrastructure.docker.version"
    value = "v1.14.0" # Standard für lokale KinD-Tests
  }
}

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = "v1.16.2" # Stabile cert-manager Version
  namespace        = "cert-manager"
  create_namespace = true

  set {
    name  = "crds.enabled"
    value = "true"
  }
}

resource "kubernetes_namespace" "argocd" {
  depends_on = [kind_cluster.capi_mgmt]
  metadata { name = "argocd" }
}

data "sops_file" "my_secrets" {
  source_file = "secrets.enc.json"
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  version    = "10.20.9"

  set {
    name  = "configs.params.server\\.insecure"
    value = "true"
  }

  set {
    name  = "server.service.type"
    value = "NodePort"
  }

  set {
    name  = "server.service.nodePort"
    value = "30080"
  }
  set {
    name  = "configs.secret.argocdServerAdminPassword"
    value = data.sops_file.my_secrets.data["argocd_admin_bcrypt_hash"]
  }

}
