output "zone_id" {
  description = "Route 53 private zone ID"
  value       = aws_route53_zone.private.zone_id
}