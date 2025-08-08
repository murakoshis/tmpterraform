# ACM Certificate for demo1.demupa.net
resource "aws_acm_certificate" "main" {
  domain_name       = "demo1.demupa.net"
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "rands-demo1-certificate"
  }
}

# ACM Certificate Validation
resource "aws_acm_certificate_validation" "main" {
  certificate_arn         = aws_acm_certificate.main.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}