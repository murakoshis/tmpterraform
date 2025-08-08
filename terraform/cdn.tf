# CloudFront Distribution
resource "aws_cloudfront_distribution" "main" {
  #checkov:skip=CKV_AWS_86:アクセスログ設定は要件外のため不要
  #checkov:skip=CKV2_AWS_32:レスポンスヘッダーポリシーは開発環境のため不要
  #checkov:skip=CKV_AWS_305:デフォルトルートオブジェクトは必要であればアプリ側で指定するため不要
  #checkov:skip=CKV_AWS_310:フェイルオーバーは要件外のため不要
  #checkov:skip=CKV_AWS_374:地域制限は要件にないため不要
  #checkov:skip=CKV2_AWS_47:WAF WebACLでLog4j対策実装済み
  enabled         = true
  is_ipv6_enabled = true
  comment         = "CloudFront distribution for Rands Demo1"
  price_class     = "PriceClass_200"
  web_acl_id      = aws_wafv2_web_acl.cloudfront.arn
  # aliases         = ["demo1.demupa.net"]  # Temporarily disabled for certificate migration

  origin {
    domain_name = aws_lb.main.dns_name
    origin_id   = "ALB-${aws_lb.main.id}"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  default_cache_behavior {
    allowed_methods  = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "ALB-${aws_lb.main.id}"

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
    cloudfront_default_certificate = true  # Temporarily use default certificate for migration
    # acm_certificate_arn      = aws_acm_certificate_validation.main.certificate_arn
    # ssl_support_method       = "sni-only"
    # minimum_protocol_version = "TLSv1.2_2021"
  }

  tags = {
    Name = "rands-demo1-cloudfront"
  }

  depends_on = [aws_wafv2_web_acl.cloudfront]
}

resource "aws_wafv2_web_acl" "cloudfront" {
  #checkov:skip=CKV2_AWS_31:監査ログは要件外のため不要
  provider = aws.us-east-1
  name     = "rands-demo1-cloudfront-waf"
  scope    = "CLOUDFRONT"

  default_action {
    allow {}
  }

  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "AWSManagedRulesCommonRuleSetMetric"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "AWSManagedRulesKnownBadInputsRuleSetMetric"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesAnonymousIpList"
    priority = 3

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        # 'IPList' を 'IpList' に修正
        name        = "AWSManagedRulesAnonymousIpList"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "AWSManagedRulesAnonymousIpListMetric"
      sampled_requests_enabled   = true
    }
  }

  # Rate Limiting Rule (レート制限)
  rule {
    name     = "RateLimitRule"
    priority = 4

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
      metric_name                = "RateLimitRuleMetric"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "rands-demo1-cloudfront-waf"
    sampled_requests_enabled   = true
  }

  tags = {
    Name = "rands-demo1-cloudfront-waf"
  }
}

# KMS Key for WAF Logs (us-east-1)
resource "aws_kms_key" "waf_logs" {
  provider                = aws.us-east-1
  description             = "KMS key for WAF CloudWatch logs - Rands Demo1"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow CloudWatch Logs"
        Effect = "Allow"
        Principal = {
          Service = "logs.us-east-1.amazonaws.com"
        }
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:CreateGrant",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          ArnLike = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:aws:logs:us-east-1:${data.aws_caller_identity.current.account_id}:log-group:/aws/wafv2/rands-demo1-cloudfront-waf"
          }
        }
      }
    ]
  })

  tags = {
    Name = "rands-demo1-waf-logs-kms-key"
  }
}

resource "aws_kms_alias" "waf_logs" {
  provider      = aws.us-east-1
  name          = "alias/rands-demo1-waf-logs"
  target_key_id = aws_kms_key.waf_logs.key_id
}

# CloudWatch Log Group for WAF
resource "aws_cloudwatch_log_group" "waf" {
  provider          = aws.us-east-1
  name              = "/aws/wafv2/rands-demo1-cloudfront-waf"
  retention_in_days = 365
  kms_key_id        = aws_kms_key.waf_logs.arn

  tags = {
    Name = "rands-demo1-waf-logs"
  }
}
