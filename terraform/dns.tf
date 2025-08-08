# Route53 Hosted Zone
resource "aws_route53_zone" "main" {
  #checkov:skip=CKV2_AWS_38:開発環境のためDNSSECは無効化
  #checkov:skip=CKV2_AWS_39:開発環境のためDNSクエリログは無効化
  name = "demupa.net"

  tags = {
    Name = "rands-demo1-hosted-zone"
  }
}

# Route53 A Record for CloudFront
resource "aws_route53_record" "demo1" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "demo1.demupa.net"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.main.domain_name
    zone_id                = aws_cloudfront_distribution.main.hosted_zone_id
    evaluate_target_health = false
  }
}

# Route53 Records for ACM Certificate Validation
resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.main.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  zone_id         = aws_route53_zone.main.zone_id
  name            = each.value.name
  type            = each.value.type
  records         = [each.value.record]
  ttl             = 60
}

# ACM Certificate for demo1.demupa.net (must be in us-east-1 for CloudFront)
resource "aws_acm_certificate" "main" {
  provider          = aws.us-east-1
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
  provider                = aws.us-east-1
  certificate_arn         = aws_acm_certificate.main.arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}