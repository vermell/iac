terraform {
  required_version = ">= 1.8.0, < 2.0.0"

  required_providers {
    docker = { source = "kreuzwerker/docker", version = "~> 4.7.0" }
    talos  = { source = "siderolabs/talos", version = "~> 0.12" }
    local  = { source = "hashicorp/local", version = "~> 2.5" }
  }
}

provider "docker" {}

provider "talos" {}
