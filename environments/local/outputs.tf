resource "local_sensitive_file" "kubeconfig" {
  filename        = "${path.module}/kubeconfig"
  content         = talos_cluster_kubeconfig.this.kubeconfig_raw
  file_permission = "0600"
}

resource "local_sensitive_file" "talosconfig" {
  filename        = "${path.module}/talosconfig"
  content         = data.talos_client_configuration.this.talos_config
  file_permission = "0600"
}

output "cluster_endpoint" {
  value = local.cluster_endpoint
}

output "nodes" {
  value = {
    for name, node in local.nodes :
    name => node.ip
  }
}

output "kubeconfig_path" {
  value = abspath(local_sensitive_file.kubeconfig.filename)
}

output "talosconfig_path" {
  value = abspath(local_sensitive_file.talosconfig.filename)
}
