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