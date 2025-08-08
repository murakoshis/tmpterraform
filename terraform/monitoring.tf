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