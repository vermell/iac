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
    }
  }
}
#
# # 2. Cluster API Operator Komponenten
# resource "kubernetes_namespace" "capi_operator" {
#   depends_on = [kind_cluster.capi_mgmt]
#   metadata { name = "capi-operator-system" }
# }
#
# resource "helm_release" "capi_operator" {
#   name       = "capi-operator"
#   repository = "https://github.io"
#   chart      = "cluster-api-operator"
#   namespace  = kubernetes_namespace.capi_operator.metadata[0].name
#   version    = "0.14.0"
#
#   set {
#     name  = "core"
#     value = "cluster-api"
#   }
#   set {
#     name  = "bootstrap"
#     value = "kubeadm"
#   }
#   set {
#     name  = "controlPlane"
#     value = "kubeadm"
#   }
#   set {
#     name  = "infrastructure"
#     value = "docker" # Standard für lokale KinD-Tests, bei Bedarf anpassen
#   }
# }
#
# # 3. Argo CD Komponenten
# resource "kubernetes_namespace" "argocd" {
#   depends_on = [kind_cluster.capi_mgmt]
#   metadata { name = "argocd" }
# }
#
# resource "helm_release" "argocd" {
#   name       = "argocd"
#   repository = "https://github.io"
#   chart      = "argo-cd"
#   namespace  = kubernetes_namespace.argocd.metadata[0].name
#   version    = "7.7.0" # Stabile Argo-Version
#
#   # Deaktiviert TLS für den lokalen Ingress/Port-Forward (erleichtert lokales Testen)
#   set {
#     name  = "configs.params.server\\.insecure"
#     value = "true"
#   }
# }
