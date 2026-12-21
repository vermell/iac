resource "kubernetes_namespace" "argocd" {
  depends_on = [kind_cluster.mgmt_cluster]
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
