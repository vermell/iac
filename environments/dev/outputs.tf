resource "local_file" "kubeconfig" {
  content  = kind_cluster.capi_mgmt.kubeconfig
  filename = "${path.module}/kubeconfig"
}
