# Data sources
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# VPC and Networking
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "ai-rands-vpc"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_subnet" "public_1a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-northeast-1a"
  map_public_ip_on_launch = true

  tags = {
    Name        = "ai-rands-public-subnet-1a"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_subnet" "public_1c" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "ap-northeast-1c"
  map_public_ip_on_launch = true

  tags = {
    Name        = "ai-rands-public-subnet-1c"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name        = "ai-rands-igw"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name        = "ai-rands-public-rt"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_route_table_association" "public_1a" {
  subnet_id      = aws_subnet.public_1a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_1c" {
  subnet_id      = aws_subnet.public_1c.id
  route_table_id = aws_route_table.public.id
}

# Security Groups
resource "aws_security_group" "web" {
  name        = "ai-rands-web-sg"
  description = "Security group for web servers"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "ai-rands-web-sg"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

# Route 53
resource "aws_route53_zone" "main" {
  name = "ai.rands-co.work"

  tags = {
    Name        = "ai.rands-co.work"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

# ACM Certificate (for CloudFront - must be in us-east-1)
# CloudFrontで使用するACM証明書は必ずus-east-1リージョンに作成する必要があります
# これはCloudFrontがグローバルサービスでus-east-1のリソースを参照するAWSの仕様です
resource "aws_acm_certificate" "main" {
  provider          = aws.us-east-1
  domain_name       = "ai.rands-co.work"
  validation_method = "DNS"

  subject_alternative_names = [
    "*.ai.rands-co.work"
  ]

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name        = "ai.rands-co.work-cert"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.main.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.main.zone_id
}

resource "aws_acm_certificate_validation" "main" {
  certificate_arn         = aws_acm_certificate.main.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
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

# Application Load Balancer
resource "aws_lb" "main" {
  name               = "ai-rands-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.web.id]
  subnets            = [aws_subnet.public_1a.id, aws_subnet.public_1c.id]

  enable_deletion_protection = false

  tags = {
    Name        = "ai-rands-alb"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_lb_target_group" "main" {
  name     = "ai-rands-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 30
    path                = "/"
    matcher             = "200"
  }

  tags = {
    Name        = "ai-rands-tg"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

resource "aws_lb_target_group_attachment" "t2_micro" {
  target_group_arn = aws_lb_target_group.main.arn
  target_id        = aws_instance.t2_micro.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "t3_xlarge" {
  target_group_arn = aws_lb_target_group.main.arn
  target_id        = aws_instance.t3_xlarge.id
  port             = 80
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

# WAF WebACL
# CloudFront用のWAFも必ずus-east-1リージョンに作成する必要があります
# scopeが"CLOUDFRONT"の場合、us-east-1リージョンでのみ作成可能です
resource "aws_wafv2_web_acl" "main" {
  name  = "ai-rands-waf"
  scope = "CLOUDFRONT"
  provider = aws.us-east-1

  default_action {
    allow {}
  }

  rule {
    name     = "RateLimitRule"
    priority = 1

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = 2000
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimitRule"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "ai-rands-waf"
    sampled_requests_enabled   = true
  }

  tags = {
    Name        = "ai-rands-waf"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

# CloudFront Distribution
resource "aws_cloudfront_distribution" "main" {
  origin {
    domain_name = aws_lb.main.dns_name
    origin_id   = "ALB-${aws_lb.main.name}"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "https-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  enabled             = true
  is_ipv6_enabled     = true
  comment             = "CloudFront distribution for ai.rands-co.work"
  default_root_object = "index.html"

  aliases = ["ai.rands-co.work"]

  default_cache_behavior {
    allowed_methods  = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "ALB-${aws_lb.main.name}"

    forwarded_values {
      query_string = true
      headers      = ["*"]

      cookies {
        forward = "all"
      }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 3600
    max_ttl                = 86400
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn = aws_acm_certificate.main.arn
    ssl_support_method  = "sni-only"
  }

  web_acl_id = aws_wafv2_web_acl.main.arn

  tags = {
    Name        = "ai.rands-co.work-cf"
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

# Route 53 Record for CloudFront
resource "aws_route53_record" "main" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "ai.rands-co.work"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.main.domain_name
    zone_id                = aws_cloudfront_distribution.main.hosted_zone_id
    evaluate_target_health = false
  }
}

# S3 Bucket (keeping the existing one)
resource "aws_s3_bucket" "dummy" {
  bucket = "myproject-dummy"

  tags = {
    Name        = "myproject-dummy"
    Environment = "development"
    ManagedBy   = "terraform"
  }
}