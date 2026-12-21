terraform {
  required_version = ">= 1.0.0"
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.24"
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
  }
}

provider "kind" {}


provider "kubernetes" {
  host                   = kind_cluster.mgmt_cluster.endpoint
  client_certificate     = kind_cluster.mgmt_cluster.client_certificate
  client_key             = kind_cluster.mgmt_cluster.client_key
  cluster_ca_certificate = kind_cluster.mgmt_cluster.cluster_ca_certificate
}

provider "helm" {
  kubernetes {
    host                   = kind_cluster.mgmt_cluster.endpoint
    client_certificate     = kind_cluster.mgmt_cluster.client_certificate
    client_key             = kind_cluster.mgmt_cluster.client_key
    cluster_ca_certificate = kind_cluster.mgmt_cluster.cluster_ca_certificate
  }
}
