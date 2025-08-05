# Data sources
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# EC2 Instances
resource "aws_instance" "t2_micro" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public_1a.id
  vpc_security_group_ids = [aws_security_group.web.id]

  tags = {
    Name        = "ai-rands-t2-micro"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_instance" "t3_xlarge" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.xlarge"
  subnet_id              = aws_subnet.public_1c.id
  vpc_security_group_ids = [aws_security_group.web.id]

  tags = {
    Name        = "ai-rands-t3-xlarge"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}