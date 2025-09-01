# Helm releases for ingress-nginx

resource "helm_release" "ingress_nginx_a" {
  provider = helm.cluster-a

  name             = "ingress-nginx"
  repository       = "https://kubernetes.github.io/ingress-nginx"
  chart            = "ingress-nginx"
  namespace        = "ingress-nginx"
  create_namespace = true

  values = [
    yamlencode({
      controller = {
        service = {
          annotations = {
            "service.beta.kubernetes.io/aws-load-balancer-internal" = "true"
          }
        }
      }
    })
  ]

  depends_on = [var.kops_dependency]
}

resource "helm_release" "ingress_nginx_b" {
  provider = helm.cluster-b

  name             = "ingress-nginx"
  repository       = "https://kubernetes.github.io/ingress-nginx"
  chart            = "ingress-nginx"
  namespace        = "ingress-nginx"
  create_namespace = true

  values = [
    yamlencode({
      controller = {
        service = {
          annotations = {
            "service.beta.kubernetes.io/aws-load-balancer-internal" = "true"
          }
        }
      }
    })
  ]

  depends_on = [var.kops_dependency]
}

# Helm releases for external-dns

resource "helm_release" "external_dns_a" {
  provider = helm.cluster-a

  name             = "external-dns"
  repository       = "https://kubernetes-sigs.github.io/external-dns"
  chart            = "external-dns"
  namespace        = "external-dns"
  create_namespace = true

  values = [
    yamlencode({
      provider     = "aws"
      aws = {
        zoneType = "private"
      }
      domainFilters = [var.domain_name]
      txtOwnerId   = var.zone_id
    })
  ]

  depends_on = [var.route53_dependency, var.kops_dependency]
}

resource "helm_release" "external_dns_b" {
  provider = helm.cluster-b

  name             = "external-dns"
  repository       = "https://kubernetes-sigs.github.io/external-dns"
  chart            = "external-dns"
  namespace        = "external-dns"
  create_namespace = true

  values = [
    yamlencode({
      provider     = "aws"
      aws = {
        zoneType = "private"
      }
      domainFilters = [var.domain_name]
      txtOwnerId   = var.zone_id
    })
  ]

  depends_on = [var.route53_dependency, var.kops_dependency]
}