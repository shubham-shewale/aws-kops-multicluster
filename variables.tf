variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "cluster_a_cidr" {
  description = "CIDR for Cluster A VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "cluster_b_cidr" {
  description = "CIDR for Cluster B VPC"
  type        = string
  default     = "10.1.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "At least two availability zones must be specified."
  }
}

variable "domain_name" {
  description = "Private domain name"
  type        = string
  default     = "corp.internal"
}

variable "cluster_a_name" {
  description = "Name for Cluster A"
  type        = string
  default     = "cluster-a.example.com"

  validation {
    condition     = can(regex("^[a-z0-9.-]+$", var.cluster_a_name))
    error_message = "Cluster A name must contain only lowercase letters, numbers, hyphens, and periods."
  }
}

variable "cluster_b_name" {
  description = "Name for Cluster B"
  type        = string
  default     = "cluster-b.example.com"

  validation {
    condition     = can(regex("^[a-z0-9.-]+$", var.cluster_b_name))
    error_message = "Cluster B name must contain only lowercase letters, numbers, hyphens, and periods."
  }
}

variable "s3_bucket_name" {
  description = "S3 bucket for kOps state"
  type        = string
  default     = "kops-state-bucket"

  validation {
    condition     = can(regex("^[a-z0-9.-]{3,63}$", var.s3_bucket_name))
    error_message = "S3 bucket name must be between 3 and 63 characters, contain only lowercase letters, numbers, hyphens, and periods."
  }
}

variable "iam_role_name" {
  description = "IAM role name for kOps"
  type        = string
  default     = "kops-role"

  validation {
    condition     = can(regex("^[a-zA-Z0-9+=,.@-]{1,64}$", var.iam_role_name))
    error_message = "IAM role name must be between 1 and 64 characters and contain only alphanumeric characters and +=,.@- symbols."
  }
}

variable "cluster_a_kubeconfig_path" {
  description = "Path to kubeconfig for Cluster A"
  type        = string
  default     = "~/.kube/cluster-a.config"
}

variable "cluster_b_kubeconfig_path" {
  description = "Path to kubeconfig for Cluster B"
  type        = string
  default     = "~/.kube/cluster-b.config"
}