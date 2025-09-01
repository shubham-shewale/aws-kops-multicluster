resource "aws_vpc" "cluster_a" {
  cidr_block           = var.cluster_a_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "cluster-a-vpc"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
    ManagedBy   = "terraform"
  }
}

resource "aws_subnet" "cluster_a" {
  vpc_id            = aws_vpc.cluster_a.id
  cidr_block        = cidrsubnet(var.cluster_a_cidr, 8, 0)
  availability_zone = var.availability_zones[0]

  tags = {
    Name        = "cluster-a-subnet"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
    ManagedBy   = "terraform"
  }
}

resource "aws_internet_gateway" "cluster_a" {
  vpc_id = aws_vpc.cluster_a.id

  tags = {
    Name        = "cluster-a-igw"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
    ManagedBy   = "terraform"
  }
}

resource "aws_route_table" "cluster_a" {
  vpc_id = aws_vpc.cluster_a.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cluster_a.id
  }

  tags = {
    Name        = "cluster-a-rt"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-a"
    ManagedBy   = "terraform"
  }
}

resource "aws_route_table_association" "cluster_a" {
  subnet_id      = aws_subnet.cluster_a.id
  route_table_id = aws_route_table.cluster_a.id
}

resource "aws_vpc" "cluster_b" {
  cidr_block           = var.cluster_b_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "cluster-b-vpc"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
    ManagedBy   = "terraform"
  }
}

resource "aws_subnet" "cluster_b" {
  vpc_id            = aws_vpc.cluster_b.id
  cidr_block        = cidrsubnet(var.cluster_b_cidr, 8, 0)
  availability_zone = var.availability_zones[1]

  tags = {
    Name        = "cluster-b-subnet"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
    ManagedBy   = "terraform"
  }
}

resource "aws_internet_gateway" "cluster_b" {
  vpc_id = aws_vpc.cluster_b.id

  tags = {
    Name        = "cluster-b-igw"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
    ManagedBy   = "terraform"
  }
}

resource "aws_route_table" "cluster_b" {
  vpc_id = aws_vpc.cluster_b.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cluster_b.id
  }

  tags = {
    Name        = "cluster-b-rt"
    Environment = "production"
    Project     = "kops-multicluster"
    Cluster     = "cluster-b"
    ManagedBy   = "terraform"
  }
}

resource "aws_route_table_association" "cluster_b" {
  subnet_id      = aws_subnet.cluster_b.id
  route_table_id = aws_route_table.cluster_b.id
}