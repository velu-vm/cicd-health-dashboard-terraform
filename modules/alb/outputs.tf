# ALB Information
output "alb_id" {
  description = "ID of the ALB"
  value       = aws_lb.main.id
}

output "alb_arn" {
  description = "ARN of the ALB"
  value       = aws_lb.main.arn
}

output "alb_dns_name" {
  description = "DNS name of the ALB"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the ALB"
  value       = aws_lb.main.zone_id
}

output "alb_hosted_zone_id" {
  description = "Hosted zone ID of the ALB (alias for zone_id)"
  value       = aws_lb.main.zone_id
}

# Target Group Information
output "backend_target_group_id" {
  description = "ID of the backend target group"
  value       = aws_lb_target_group.backend.id
}

output "backend_target_group_arn" {
  description = "ARN of the backend target group"
  value       = aws_lb_target_group.backend.arn
}

output "frontend_target_group_id" {
  description = "ID of the frontend target group (if created)"
  value       = var.create_frontend_target_group ? aws_lb_target_group.frontend[0].id : null
}

output "frontend_target_group_arn" {
  description = "ARN of the frontend target group (if created)"
  value       = var.create_frontend_target_group ? aws_lb_target_group.frontend[0].arn : null
}

# Listener Information
output "http_listener_arn" {
  description = "ARN of the HTTP listener"
  value       = aws_lb_listener.http.arn
}

output "https_listener_arn" {
  description = "ARN of the HTTPS listener (if created)"
  value       = var.certificate_arn != "" ? aws_lb_listener.https[0].arn : null
}

# Application URLs
output "application_url" {
  description = "URL to access the application"
  value       = var.certificate_arn != "" ? "https://${aws_lb.main.dns_name}" : "http://${aws_lb.main.dns_name}"
}

output "api_url" {
  description = "URL to access the API"
  value       = var.certificate_arn != "" ? "https://${aws_lb.main.dns_name}/api" : "http://${aws_lb.main.dns_name}/api"
}

# Security Group and Network Information
output "alb_security_groups" {
  description = "Security groups attached to the ALB"
  value       = aws_lb.main.security_groups
}

output "alb_subnets" {
  description = "Subnets attached to the ALB"
  value       = aws_lb.main.subnets
}
