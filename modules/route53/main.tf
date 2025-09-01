resource "aws_route53_zone" "private" {
  name = var.domain_name

  vpc {
    vpc_id = var.vpc_a_id
  }

  vpc {
    vpc_id = var.vpc_b_id
  }

  tags = {
    Name        = "corp-internal"
    Environment = "production"
    Project     = "kops-multicluster"
    ManagedBy   = "terraform"
  }

  lifecycle {
    prevent_destroy = true
  }
}