variable "domain_name" {
  description = "Private domain name"
  type        = string
}

variable "zone_id" {
  description = "Route 53 private zone ID"
  type        = string
}

variable "kops_dependency" {
  description = "Dependency on kOps module"
  type        = any
  default     = null
}

variable "route53_dependency" {
  description = "Dependency on Route53 module"
  type        = any
  default     = null
}