resource "local_file" "kubeconfig" {
  content  = kind_cluster.mgmt_cluster.kubeconfig
  filename = "${path.module}/kubeconfig"
}
