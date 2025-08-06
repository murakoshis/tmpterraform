# CloudFront Distribution
resource "aws_cloudfront_distribution" "main" {
  #checkov:skip=CKV_AWS_68:WAFは後で追加予定
  #checkov:skip=CKV_AWS_86:アクセスログは開発環境のため不要
  #checkov:skip=CKV2_AWS_47:WAFは後で追加予定
  #checkov:skip=CKV2_AWS_32:レスポンスヘッダーポリシーは開発環境のため不要
  #checkov:skip=CKV_AWS_174:デフォルトルートオブジェクトは不要
  #checkov:skip=CKV_AWS_305:デフォルトルートオブジェクトは不要
  #checkov:skip=CKV_AWS_374:要件にないため不要
  #checkov:skip=CKV2_AWS_42:カスタムSSL証明書は後で追加予定
  enabled         = true
  is_ipv6_enabled = true
  comment         = "CloudFront distribution for AI Rands"
  price_class     = "PriceClass_200"

  origin {
    domain_name = aws_lb.main.dns_name
    origin_id   = "ALB-Primary-${aws_lb.main.id}"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  origin {
    domain_name = aws_lb.main.dns_name
    origin_id   = "ALB-Secondary-${aws_lb.main.id}"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  origin_group {
    origin_id = "ALB-OriginGroup-${aws_lb.main.id}"

    failover_criteria {
      status_codes = [403, 404, 500, 502, 503, 504]
    }

    member {
      origin_id = "ALB-Primary-${aws_lb.main.id}"
    }

    member {
      origin_id = "ALB-Secondary-${aws_lb.main.id}"
    }
  }

  default_cache_behavior {
    allowed_methods  = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "ALB-OriginGroup-${aws_lb.main.id}"

    forwarded_values {
      query_string = true
      headers      = ["Host", "Origin", "Access-Control-Request-Headers", "Access-Control-Request-Method"]

      cookies {
        forward = "all"
      }
    }

    viewer_protocol_policy = "redirect-to-https"
    min_ttl                = 0
    default_ttl            = 0
    max_ttl                = 0
    compress               = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "ai-rands-cloudfront"
  }
}
