data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_instance" "java_app" {
  ami                         = data.aws_ami.amazon_linux_2.id
  instance_type               = "t3.micro"
  ebs_optimized               = true
  subnet_id                   = aws_subnet.private_for_ec2_1.id
  vpc_security_group_ids      = [aws_security_group.java_app.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = false
  monitoring                  = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 128
    encrypted             = true
    delete_on_termination = true
  }

  user_data = <<-EOF
    #!/bin/bash
    sudo dnf update -y
    sudo dnf install -y docker
    sudo systemctl start docker
    sudo systemctl enable docker
  EOF

  tags = {
    Name = "rands-demo1-ap-server-java-app"
  }
}

resource "aws_instance" "dify" {
  ami                         = data.aws_ami.amazon_linux_2.id
  instance_type               = "t3.micro"
  ebs_optimized               = true
  subnet_id                   = aws_subnet.private_for_ec2_2.id
  vpc_security_group_ids      = [aws_security_group.dify.id]
  iam_instance_profile        = aws_iam_instance_profile.ec2.name
  associate_public_ip_address = false
  monitoring                  = true

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 128
    encrypted             = true
    delete_on_termination = true
  }

  user_data = <<-EOF
    #!/bin/bash
    sudo dnf update -y
    sudo dnf install -y docker
    sudo systemctl start docker
    sudo systemctl enable docker
  EOF

  tags = {
    Name = "rands-demo1-ap-server-dify"
  }
}