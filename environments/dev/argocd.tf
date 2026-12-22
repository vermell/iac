data "sops_file" "my_secrets" {
  source_file = "secrets.enc.json"
}

resource "helm_release" "argocd" {
  depends_on       = [cilium.default]
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  create_namespace = true
  namespace        = "argocd"
  version          = "10.20.9"

  values = [
    yamlencode({
      configs = {
        params = {
          "server.insecure" = true
        }
        secret = {
          argocdServerAdminPassword = data.sops_file.my_secrets.data["argocd_admin_bcrypt_hash"]
        }
      }
      server = {
        service = {
          type = "ClusterIP"
        }
        ingress = {
          enabled          = true
          ingressClassName = "cilium"
          hostname         = "argocd.mgmt.internal"
          extraHosts = [
            {
              name = "argocd.argocd.${local.private_domain}"
              path = "/"
            }
          ]
        }
      }
    })
  ]

}
