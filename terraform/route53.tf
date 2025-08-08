# Route53 Hosted Zone
resource "aws_route53_zone" "main" {
  #checkov:skip=CKV2_AWS_38:開発環境のためDNSSECは無効化
  #checkov:skip=CKV2_AWS_39:開発環境のためDNSクエリログは無効化
  name = "demupa.net"

  tags = {
    Name = "rands-demo1-hosted-zone"
  }
}

# Route53 A Record for ALB
resource "aws_route53_record" "demo1" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "demo1.demupa.net"
  type    = "A"

  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = true
  }
}