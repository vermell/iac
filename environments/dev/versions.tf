terraform {
  required_version = ">= 1.0.0"
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.5.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
    local = {
      source  = "hashicorp/local",
      version = "~> 2.5"
    }
    sops = {
      source  = "carlpett/sops"
      version = "~> 1.0"
    }
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
    cilium = {
      source  = "littlejo/cilium"
      version = "~> 0.4.0"
    }

    kubectl = {
      source  = "alekc/kubectl"
      version = "~> 2.1.0"
    }
  }
}

provider "kind" {}

provider "docker" {}

provider "kubectl" {
  host                   = kind_cluster.mgmt_cluster.endpoint
  client_certificate     = kind_cluster.mgmt_cluster.client_certificate
  client_key             = kind_cluster.mgmt_cluster.client_key
  cluster_ca_certificate = kind_cluster.mgmt_cluster.cluster_ca_certificate
  load_config_file       = false
}

provider "helm" {
  kubernetes {
    host                   = kind_cluster.mgmt_cluster.endpoint
    client_certificate     = kind_cluster.mgmt_cluster.client_certificate
    client_key             = kind_cluster.mgmt_cluster.client_key
    cluster_ca_certificate = kind_cluster.mgmt_cluster.cluster_ca_certificate
  }
}


provider "cilium" {
  config_path = kind_cluster.mgmt_cluster.kubeconfig_path
}
