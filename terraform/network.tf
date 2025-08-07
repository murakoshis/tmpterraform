resource "aws_vpc" "main" {
  #checkov:skip=CKV2_AWS_11:要件外のため
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "rands-demo1-vpc"
  }
}

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "rands-demo1-igw"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = {
    Name = "rands-demo1-public-root-table"
  }
}

resource "aws_subnet" "public_for_alb_1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-northeast-1a"
  map_public_ip_on_launch = false

  tags = {
    Name = "rands-demo1-public-subnet01a"
  }
}

resource "aws_subnet" "public_for_alb_2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "ap-northeast-1c"
  map_public_ip_on_launch = false

  tags = {
    Name = "rands-demo1-public-subnet02c"
  }
}

resource "aws_route_table_association" "public_for_alb_1" {
  subnet_id      = aws_subnet.public_for_alb_1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_for_alb_2" {
  subnet_id      = aws_subnet.public_for_alb_2.id
  route_table_id = aws_route_table.public.id
}

resource "aws_subnet" "private_for_ec2_1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.10.0/24"
  availability_zone       = "ap-northeast-1a"
  map_public_ip_on_launch = false

  tags = {
    Name = "rands-demo1-private-subnet-ec2-1"
  }
}

resource "aws_subnet" "private_for_ec2_2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.11.0/24"
  availability_zone       = "ap-northeast-1c"
  map_public_ip_on_launch = false

  tags = {
    Name = "rands-demo1-private-subnet-ec2-2"
  }
}

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "rands-demo1-public-eip"
  }
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public_for_alb_1.id

  tags = {
    Name = "rands-demo1-nat-gw-01"
  }

  depends_on = [aws_internet_gateway.gw]
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name = "rands-demo1-private-root-table"
  }
}

resource "aws_route_table_association" "private_for_ec2_1" {
  subnet_id      = aws_subnet.private_for_ec2_1.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_for_ec2_2" {
  subnet_id      = aws_subnet.private_for_ec2_2.id
  route_table_id = aws_route_table.private.id
}

resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.main.id
}
