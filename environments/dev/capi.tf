# 2. Cluster API Operator Komponenten
resource "kubernetes_namespace" "capi_operator" {
  depends_on = [kind_cluster.mgmt_cluster]
  metadata { name = "capi-operator-system" }
}

resource "helm_release" "capi_operator" {
  name       = "capi-operator"
  repository = "https://kubernetes-sigs.github.io/cluster-api-operator"
  chart      = "cluster-api-operator"
  version    = "0.30.1" # Aktuelle stabile Version des Operators
  namespace  = kubernetes_namespace.capi_operator.metadata[0].name

  depends_on = [helm_release.cert_manager]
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
