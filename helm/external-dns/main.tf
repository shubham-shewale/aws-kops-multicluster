# Helm releases for external-dns

resource "helm_release" "external_dns_a" {
  provider = helm.cluster-a

  name       = "external-dns"
  repository = "https://kubernetes-sigs.github.io/external-dns"
  chart      = "external-dns"
  namespace  = "external-dns"
  create_namespace = true

  set {
    name  = "provider"
    value = "aws"
  }

  set {
    name  = "aws.zoneType"
    value = "private"
  }

  set {
    name  = "domainFilters[0]"
    value = var.domain_name
  }

  set {
    name  = "txtOwnerId"
    value = var.zone_id
  }
}

resource "helm_release" "external_dns_b" {
  provider = helm.cluster-b

  name       = "external-dns"
  repository = "https://kubernetes-sigs.github.io/external-dns"
  chart      = "external-dns"
  namespace  = "external-dns"
  create_namespace = true

  set {
    name  = "provider"
    value = "aws"
  }

  set {
    name  = "aws.zoneType"
    value = "private"
  }

  set {
    name  = "domainFilters[0]"
    value = "corp.internal"
  }

  set {
    name  = "txtOwnerId"
    value = "Z123456789"  # Replace with actual zone_id
  }
}