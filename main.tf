terraform {
  required_version = "~> 1.8"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.11"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
  }

  backend "local" {}
}

locals {
  cluster_a_kubeconfig_path = var.cluster_a_kubeconfig_path
  cluster_b_kubeconfig_path = var.cluster_b_kubeconfig_path
}

provider "aws" {
  region = var.region
}

# Providers for cluster-a
provider "helm" {
  alias = "cluster-a"
}

provider "kubernetes" {
  alias       = "cluster-a"
  config_path = local.cluster_a_kubeconfig_path
}

# Providers for cluster-b
provider "helm" {
  alias = "cluster-b"
}

provider "kubernetes" {
  alias       = "cluster-b"
  config_path = local.cluster_b_kubeconfig_path
}

module "network" {
  source = "./modules/network"

  region             = var.region
  cluster_a_cidr     = var.cluster_a_cidr
  cluster_b_cidr     = var.cluster_b_cidr
  availability_zones = var.availability_zones
}

module "peering" {
  source = "./modules/peering"

  vpc_a_id         = module.network.vpc_a_id
  vpc_b_id         = module.network.vpc_b_id
  vpc_a_cidr       = var.cluster_a_cidr
  vpc_b_cidr       = var.cluster_b_cidr
  route_table_a_id = module.network.route_table_a_id
  route_table_b_id = module.network.route_table_b_id
}

module "route53" {
  source = "./modules/route53"

  vpc_a_id    = module.network.vpc_a_id
  vpc_b_id    = module.network.vpc_b_id
  domain_name = var.domain_name
}

module "kops" {
  source = "./modules/kops"

  region         = var.region
  cluster_a_name = var.cluster_a_name
  cluster_b_name = var.cluster_b_name
  vpc_a_id       = module.network.vpc_a_id
  vpc_b_id       = module.network.vpc_b_id
  subnet_a_id    = module.network.subnet_a_id
  subnet_b_id    = module.network.subnet_b_id
  s3_bucket_name = var.s3_bucket_name
  iam_role_name  = var.iam_role_name

  depends_on = [module.network, module.peering]
}

module "helm" {
  source = "./modules/helm"

  domain_name        = var.domain_name
  zone_id            = module.route53.zone_id
  kops_dependency    = module.kops
  route53_dependency = module.route53

  depends_on = [module.kops, module.route53]
}

# Helm releases are managed in separate modules for better organization

# Sample apps
resource "kubernetes_manifest" "service_a_deployment" {
  provider = kubernetes.cluster-a

  manifest = {
    apiVersion = "apps/v1"
    kind       = "Deployment"
    metadata = {
      name      = "service-a"
      namespace = "default"
    }
    spec = {
      replicas = 1
      selector = {
        matchLabels = {
          app = "service-a"
        }
      }
      template = {
        metadata = {
          labels = {
            app = "service-a"
          }
        }
        spec = {
          containers = [{
            name  = "nginx"
            image = "nginx"
            ports = [{
              containerPort = 80
            }]
          }]
        }
      }
    }
  }

  depends_on = [module.kops]
}

resource "kubernetes_manifest" "service_a_service" {
  provider = kubernetes.cluster-a

  manifest = {
    apiVersion = "v1"
    kind       = "Service"
    metadata = {
      name      = "service-a"
      namespace = "default"
    }
    spec = {
      selector = {
        app = "service-a"
      }
      ports = [{
        port       = 80
        targetPort = 80
      }]
      type = "ClusterIP"
    }
  }

  depends_on = [module.kops]
}

resource "kubernetes_manifest" "service_a_ingress" {
  provider = kubernetes.cluster-a

  manifest = {
    apiVersion = "networking.k8s.io/v1"
    kind       = "Ingress"
    metadata = {
      name      = "service-a"
      namespace = "default"
      annotations = {
        "kubernetes.io/ingress.class" = "nginx"
      }
    }
    spec = {
      rules = [{
        host = "service-a.${var.domain_name}"
        http = {
          paths = [{
            path     = "/"
            pathType = "Prefix"
            backend = {
              service = {
                name = "service-a"
                port = {
                  number = 80
                }
              }
            }
          }]
        }
      }]
    }
  }

  depends_on = [module.helm]
}

# Similarly for service-b
resource "kubernetes_manifest" "service_b_deployment" {
  provider = kubernetes.cluster-b

  manifest = {
    apiVersion = "apps/v1"
    kind       = "Deployment"
    metadata = {
      name      = "service-b"
      namespace = "default"
    }
    spec = {
      replicas = 1
      selector = {
        matchLabels = {
          app = "service-b"
        }
      }
      template = {
        metadata = {
          labels = {
            app = "service-b"
          }
        }
        spec = {
          containers = [{
            name  = "nginx"
            image = "nginx"
            ports = [{
              containerPort = 80
            }]
          }]
        }
      }
    }
  }

  depends_on = [module.kops]
}

resource "kubernetes_manifest" "service_b_service" {
  provider = kubernetes.cluster-b

  manifest = {
    apiVersion = "v1"
    kind       = "Service"
    metadata = {
      name      = "service-b"
      namespace = "default"
    }
    spec = {
      selector = {
        app = "service-b"
      }
      ports = [{
        port       = 80
        targetPort = 80
      }]
      type = "ClusterIP"
    }
  }

  depends_on = [module.kops]
}

resource "kubernetes_manifest" "service_b_ingress" {
  provider = kubernetes.cluster-b

  manifest = {
    apiVersion = "networking.k8s.io/v1"
    kind       = "Ingress"
    metadata = {
      name      = "service-b"
      namespace = "default"
      annotations = {
        "kubernetes.io/ingress.class" = "nginx"
      }
    }
    spec = {
      rules = [{
        host = "service-b.${var.domain_name}"
        http = {
          paths = [{
            path     = "/"
            pathType = "Prefix"
            backend = {
              service = {
                name = "service-b"
                port = {
                  number = 80
                }
              }
            }
          }]
        }
      }]
    }
  }

  depends_on = [module.helm]
}

# Verification
resource "null_resource" "tests" {
  provisioner "local-exec" {
    command = <<EOF
kubectl --kubeconfig ${local.cluster_a_kubeconfig_path} get ingress service-a
kubectl --kubeconfig ${local.cluster_b_kubeconfig_path} run tester --image=busybox --rm -i --restart=Never -- sh -c "wget -qO- service-a.${var.domain_name}"
kubectl --kubeconfig ${local.cluster_a_kubeconfig_path} run tester --image=busybox --rm -i --restart=Never -- sh -c "wget -qO- service-b.${var.domain_name}"
EOF
  }

  depends_on = [
    kubernetes_manifest.service_a_ingress,
    kubernetes_manifest.service_b_ingress,
    module.helm
  ]
}
