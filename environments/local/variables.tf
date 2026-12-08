variable "cluster_name" {
  type    = string
  default = "talos-local"
}

variable "talos_version" {
  type    = string
  default = "v1.11.0"
}

variable "kubernetes_version" {
  type    = string
  default = "v1.34.0"
}

variable "network_cidr" {
  type    = string
  default = "10.50.0.0/24"
}

variable "worker_count" {
  type    = number
  default = 2
}

variable "allow_scheduling_on_controlplane" {
  type    = bool
  default = false
}
