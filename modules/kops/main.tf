resource "aws_s3_bucket" "kops_state" {
  bucket = var.s3_bucket_name

  tags = {
    Name        = "kops-state-${var.cluster_a_name}"
    Environment = "production"
    Purpose     = "kops-cluster-state"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "kops_state" {
  bucket = aws_s3_bucket.kops_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "kops_state" {
  bucket = aws_s3_bucket.kops_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "kops_state" {
  bucket = aws_s3_bucket.kops_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_iam_role" "kops" {
  name = var.iam_role_name
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

# Least privilege IAM policy for kOps
resource "aws_iam_role_policy" "kops_least_privilege" {
  name = "${var.iam_role_name}-policy"
  role = aws_iam_role.kops.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeRegions",
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSubnets",
          "ec2:DescribeVpcs",
          "ec2:DescribeVolumes",
          "ec2:DescribeSnapshots",
          "ec2:CreateVolume",
          "ec2:DeleteVolume",
          "ec2:AttachVolume",
          "ec2:DetachVolume",
          "ec2:CreateTags",
          "ec2:DeleteTags"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:GetRole",
          "iam:ListRoles",
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:UpdateRole",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "iam:CreateInstanceProfile",
          "iam:DeleteInstanceProfile",
          "iam:GetInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          "arn:aws:s3:::${var.s3_bucket_name}",
          "arn:aws:s3:::${var.s3_bucket_name}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "route53:GetHostedZone",
          "route53:ListHostedZones",
          "route53:ChangeResourceRecordSets",
          "route53:ListResourceRecordSets"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "kops" {
  name = "${var.iam_role_name}-profile"
  role = aws_iam_role.kops.name
}

# Create cluster A
resource "null_resource" "create_cluster_a" {
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      echo "Creating kOps cluster A: ${var.cluster_a_name}"
      kops create cluster \
        --name ${var.cluster_a_name} \
        --state s3://${var.s3_bucket_name} \
        --vpc ${var.vpc_a_id} \
        --subnets ${var.subnet_a_id} \
        --master-count 1 \
        --node-count 1 \
        --master-zones ${var.region}a \
        --node-zones ${var.region}a \
        --networking calico \
        --api-loadbalancer-type internal \
        --iam \
        --yes
      echo "Cluster A creation completed successfully"
    EOT

    interpreter = ["bash", "-c"]
  }

  depends_on = [aws_s3_bucket.kops_state, aws_iam_role.kops]
}

# Update cluster A
resource "null_resource" "update_cluster_a" {
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      echo "Updating kOps cluster A: ${var.cluster_a_name}"
      kops update cluster \
        --name ${var.cluster_a_name} \
        --state s3://${var.s3_bucket_name} \
        --yes
      echo "Cluster A update completed successfully"
    EOT

    interpreter = ["bash", "-c"]
  }
  depends_on = [null_resource.create_cluster_a]
}

# Export kubeconfig for A
resource "null_resource" "export_kubeconfig_a" {
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      echo "Exporting kubeconfig for cluster A: ${var.cluster_a_name}"
      mkdir -p ~/.kube
      kops export kubecfg \
        --name ${var.cluster_a_name} \
        --state s3://${var.s3_bucket_name} \
        --kubeconfig ~/.kube/cluster-a.config
      echo "Kubeconfig export for cluster A completed successfully"
    EOT

    interpreter = ["bash", "-c"]
  }
  depends_on = [null_resource.update_cluster_a]
}

# Create cluster B
resource "null_resource" "create_cluster_b" {
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      echo "Creating kOps cluster B: ${var.cluster_b_name}"
      kops create cluster \
        --name ${var.cluster_b_name} \
        --state s3://${var.s3_bucket_name} \
        --vpc ${var.vpc_b_id} \
        --subnets ${var.subnet_b_id} \
        --master-count 1 \
        --node-count 1 \
        --master-zones ${var.region}b \
        --node-zones ${var.region}b \
        --networking calico \
        --api-loadbalancer-type internal \
        --iam \
        --yes
      echo "Cluster B creation completed successfully"
    EOT

    interpreter = ["bash", "-c"]
  }

  depends_on = [aws_s3_bucket.kops_state, aws_iam_role.kops]
}

# Update cluster B
resource "null_resource" "update_cluster_b" {
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      echo "Updating kOps cluster B: ${var.cluster_b_name}"
      kops update cluster \
        --name ${var.cluster_b_name} \
        --state s3://${var.s3_bucket_name} \
        --yes
      echo "Cluster B update completed successfully"
    EOT

    interpreter = ["bash", "-c"]
  }
  depends_on = [null_resource.create_cluster_b]
}

# Export kubeconfig for B
resource "null_resource" "export_kubeconfig_b" {
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      echo "Exporting kubeconfig for cluster B: ${var.cluster_b_name}"
      mkdir -p ~/.kube
      kops export kubecfg \
        --name ${var.cluster_b_name} \
        --state s3://${var.s3_bucket_name} \
        --kubeconfig ~/.kube/cluster-b.config
      echo "Kubeconfig export for cluster B completed successfully"
    EOT

    interpreter = ["bash", "-c"]
  }
  depends_on = [null_resource.update_cluster_b]
}