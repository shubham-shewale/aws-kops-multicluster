output "vpc_a_id" {
  description = "VPC ID for Cluster A"
  value       = module.network.vpc_a_id
}

output "vpc_b_id" {
  description = "VPC ID for Cluster B"
  value       = module.network.vpc_b_id
}

output "subnet_a_id" {
  description = "Subnet ID for Cluster A"
  value       = module.network.subnet_a_id
}

output "subnet_b_id" {
  description = "Subnet ID for Cluster B"
  value       = module.network.subnet_b_id
}

output "zone_id" {
  description = "Route 53 private zone ID"
  value       = module.route53.zone_id
}

output "cluster_a_name" {
  description = "Name of Cluster A"
  value       = var.cluster_a_name
}

output "cluster_b_name" {
  description = "Name of Cluster B"
  value       = var.cluster_b_name
}