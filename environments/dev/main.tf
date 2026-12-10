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

  # Wichtig: Die CRDs (Certificate, Issuer, etc.) müssen mitinstalliert werden
  set {
    name  = "crds.enabled"
    value = "true"
  }
}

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
