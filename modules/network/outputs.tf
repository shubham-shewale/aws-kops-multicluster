output "vpc_a_id" {
  description = "VPC ID for Cluster A"
  value       = aws_vpc.cluster_a.id
}

output "vpc_b_id" {
  description = "VPC ID for Cluster B"
  value       = aws_vpc.cluster_b.id
}

output "subnet_a_id" {
  description = "Subnet ID for Cluster A"
  value       = aws_subnet.cluster_a.id
}

output "subnet_b_id" {
  description = "Subnet ID for Cluster B"
  value       = aws_subnet.cluster_b.id
}

output "route_table_a_id" {
  description = "Route table ID for Cluster A"
  value       = aws_route_table.cluster_a.id
}

output "route_table_b_id" {
  description = "Route table ID for Cluster B"
  value       = aws_route_table.cluster_b.id
}