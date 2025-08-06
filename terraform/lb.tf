resource "aws_lb" "main" {
  #checkov:skip=CKV_AWS_150:削除保護は開発環境のため不要
  #checkov:skip=CKV2_AWS_28:WAFは別途cdn.tfで設定予定
  #checkov:skip=CKV2_AWS_20:CloudFront経由でのアクセスのためHTTPを使用
  name               = "main-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [aws_subnet.public_for_alb_1.id, aws_subnet.public_for_alb_2.id]

  enable_deletion_protection       = false
  enable_http2                     = true
  enable_cross_zone_load_balancing = true
  drop_invalid_header_fields       = true

  access_logs {
    bucket  = aws_s3_bucket.alb_logs.id
    enabled = true
    prefix  = "alb-logs"
  }

  tags = {
    Name = "main-alb"
  }

  depends_on = [
    aws_s3_bucket_policy.alb_logs
  ]
}

resource "aws_lb_listener" "http" {
  #checkov:skip=CKV_AWS_2:CloudFront経由でのアクセスのためHTTPを使用
  #checkov:skip=CKV_AWS_103:HTTPプロトコルのためTLS設定不要
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.java_app.arn
  }
}

resource "aws_lb_target_group" "java_app" {
  #checkov:skip=CKV_AWS_378:内部通信（ALB-EC2間）のためHTTPを使用
  name     = "java-app-tg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/health"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  deregistration_delay = 300

  stickiness {
    type            = "lb_cookie"
    cookie_duration = 86400
    enabled         = true
  }

  tags = {
    Name = "java-app-target-group"
  }
}

resource "aws_lb_target_group_attachment" "java_app" {
  target_group_arn = aws_lb_target_group.java_app.arn
  target_id        = aws_instance.java_app.id
  port             = 8080
}
