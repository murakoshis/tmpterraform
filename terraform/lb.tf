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