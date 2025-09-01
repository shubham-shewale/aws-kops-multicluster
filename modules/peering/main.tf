resource "aws_vpc_peering_connection" "peering" {
  vpc_id      = var.vpc_a_id
  peer_vpc_id = var.vpc_b_id
  auto_accept = true

  tags = {
    Name        = "cluster-a-to-b-peering"
    Environment = "production"
    Project     = "kops-multicluster"
    ManagedBy   = "terraform"
  }
}

resource "aws_route" "a_to_b" {
  route_table_id            = var.route_table_a_id
  destination_cidr_block    = var.vpc_b_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.peering.id
}

resource "aws_route" "b_to_a" {
  route_table_id            = var.route_table_b_id
  destination_cidr_block    = var.vpc_a_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.peering.id
}