locals {
  dns_server_ip  = cidrhost(var.kind_subnet, 53) # e.g., 172.18.0.53
  private_domain = "mgmt.internal"
  pdns_api_key   = "super-secret-pdns-key"
}

resource "docker_image" "pdns" {
  name         = "powerdns/pdns-auth-49:latest"
  keep_locally = true
}

resource "docker_container" "pdns" {
  name    = "mgmt-private-dns"
  image   = docker_image.pdns.image_id
  restart = "unless-stopped"

  networks_advanced {
    name         = docker_network.kind.name
    ipv4_address = local.dns_server_ip
  }

  ports {
    internal = 53
    external = 5053
    ip       = "127.0.0.1"
    protocol = "udp"
  }
  ports {
    internal = 53
    external = 5053
    ip       = "127.0.0.1"
    protocol = "tcp"
  }

  env = [
    "PDNS_AUTH_API_KEY=${local.pdns_api_key}"
  ]

  entrypoint = ["/bin/sh", "-c"]
  command = [
    <<-EOT
cat <<EOF > /tmp/pdns.conf
launch=gsqlite3
gsqlite3-database=/var/lib/powerdns/pdns.sqlite3
api=yes
api-key=${local.pdns_api_key}
webserver=yes
webserver-address=0.0.0.0
webserver-port=8081
webserver-allow-from=0.0.0.0/0
local-address=0.0.0.0
local-port=53
EOF

if [ ! -f /var/lib/powerdns/pdns.sqlite3 ]; then
  sqlite3 /var/lib/powerdns/pdns.sqlite3 < /usr/share/doc/pdns-backend-sqlite3/schema.sqlite3.sql
fi

pdnsutil --config-dir=/tmp create-zone ${local.private_domain} ns1.${local.private_domain} || true
pdnsutil --config-dir=/tmp add-record ${local.private_domain} ns1 A 300 ${local.dns_server_ip} || true

exec pdns_server --config-dir=/tmp
EOT
  ]
}


resource "helm_release" "external_dns" {
  depends_on = [cilium.default, docker_container.pdns]

  name       = "external-dns"
  repository = "oci://registry.k8s.io/external-dns/charts"
  chart      = "external-dns"
  namespace  = "kube-system"
  version    = "1.24.0"

  values = [
    yamlencode({
      provider = {
        name = "pdns"
      }
      extraArgs = [
        "--pdns-server=http://${local.dns_server_ip}:8081",
        "--pdns-api-key=${local.pdns_api_key}",
        "--domain-filter=${local.private_domain}",
        "--source=ingress"
      ]
      interval = "10s"
      policy   = "sync"
    })
  ]
}
resource "kubectl_manifest" "test_app" {
  depends_on = [helm_release.external_dns]

  yaml_body = yamlencode({
    apiVersion = "apps/v1"
    kind       = "Deployment"
    metadata = {
      name      = "whoami"
      namespace = "default"
    }
    spec = {
      replicas = 1
      selector = {
        matchLabels = { app = "whoami" }
      }
      template = {
        metadata = {
          labels = { app = "whoami" }
        }
        spec = {
          containers = [{
            name  = "whoami"
            image = "traefik/whoami:v1.10.3"
            ports = [{ containerPort = 80 }]
          }]
        }
      }
    }
  })
}

resource "kubectl_manifest" "test_svc" {
  depends_on = [kubectl_manifest.test_app]

  yaml_body = yamlencode({
    apiVersion = "v1"
    kind       = "Service"
    metadata = {
      name      = "whoami"
      namespace = "default"
    }
    spec = {
      selector = { app = "whoami" }
      ports    = [{ port = 80, targetPort = 80 }]
    }
  })
}

resource "kubectl_manifest" "test_ingress" {
  depends_on = [kubectl_manifest.test_svc]

  yaml_body = yamlencode({
    apiVersion = "networking.k8s.io/v1"
    kind       = "Ingress"
    metadata = {
      name      = "whoami"
      namespace = "default"
    }
    spec = {
      ingressClassName = "cilium"
      rules = [{
        host = "whoami.${local.private_domain}"
        http = {
          paths = [{
            path     = "/"
            pathType = "Prefix"
            backend = {
              service = {
                name = "whoami"
                port = { number = 80 }
              }
            }
          }]
        }
      }]
    }
  })
}

output "dns_server_ip" {
  value = local.dns_server_ip
}
