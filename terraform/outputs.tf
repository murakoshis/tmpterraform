# Output Name Servers for external DNS configuration
output "name_servers" {
  value       = aws_route53_zone.main.name_servers
  description = "Name servers for the hosted zone - configure these in your external DNS"
}

output "demo1_url" {
  value       = "https://demo1.demupa.net"
  description = "URL to access the application"
}