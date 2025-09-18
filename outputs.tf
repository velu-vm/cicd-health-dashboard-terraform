# VPC Module Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "vpc_arn" {
  description = "ARN of the VPC"
  value       = module.vpc.vpc_arn
}

# Subnet Information
output "public_subnet_ids" {
  description = "List of IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "List of IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "public_subnet_cidrs" {
  description = "List of CIDR blocks of the public subnets"
  value       = module.vpc.public_subnet_cidrs
}

output "private_subnet_cidrs" {
  description = "List of CIDR blocks of the private subnets"
  value       = module.vpc.private_subnet_cidrs
}

# Internet Gateway Information
output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = module.vpc.internet_gateway_id
}

# NAT Gateway Information
output "nat_gateway_id" {
  description = "ID of the NAT Gateway (if enabled)"
  value       = module.vpc.nat_gateway_id
}

output "nat_gateway_public_ip" {
  description = "Public IP of the NAT Gateway (if enabled)"
  value       = module.vpc.nat_gateway_public_ip
}

# Security Group Information
output "web_security_group_id" {
  description = "ID of the web security group"
  value       = module.web_security_group.security_group_id
}

output "web_security_group_arn" {
  description = "ARN of the web security group"
  value       = module.web_security_group.security_group_arn
}

# Application Load Balancer Information (if enabled)
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = var.enable_load_balancer ? module.alb[0].alb_dns_name : null
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = var.enable_load_balancer ? module.alb[0].alb_zone_id : null
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = var.enable_load_balancer ? module.alb[0].alb_arn : null
}

# EC2 Instance Information
output "app_server_instance_id" {
  description = "ID of the application server EC2 instance"
  value       = module.app_server.instance_id
}

output "app_server_public_ip" {
  description = "Public IP address of the application server"
  value       = module.app_server.instance_public_ip
}

output "app_server_private_ip" {
  description = "Private IP address of the application server"
  value       = module.app_server.instance_private_ip
}

output "app_server_public_dns" {
  description = "Public DNS name of the application server"
  value       = module.app_server.instance_public_dns
}

output "app_server_availability_zone" {
  description = "Availability zone of the application server"
  value       = module.app_server.instance_availability_zone
}

# Key Pair Information
output "app_server_key_pair_name" {
  description = "Name of the key pair (if created)"
  value       = module.app_server.key_pair_name
}

# Connection Information
output "ssh_connection_command" {
  description = "SSH command to connect to the application server"
  value       = module.app_server.ssh_connection_command
}

# Application URLs
output "application_url" {
  description = "URL to access the CI/CD Health Dashboard"
  value       = var.enable_load_balancer ? module.alb[0].application_url : "http://${module.app_server.instance_public_ip}"
}

output "api_url" {
  description = "URL to access the API"
  value       = var.enable_load_balancer ? module.alb[0].api_url : "http://${module.app_server.instance_public_ip}/api"
}

output "direct_server_url" {
  description = "Direct URL to the application server"
  value       = "http://${module.app_server.instance_public_ip}"
}

# Target Group Information (if ALB is enabled)
output "backend_target_group_arn" {
  description = "ARN of the backend target group"
  value       = var.enable_load_balancer ? module.alb[0].backend_target_group_arn : null
}

# Security Group Information
output "app_security_group_id" {
  description = "ID of the application security group"
  value       = module.web_security_group.security_group_id
}

output "alb_security_group_id" {
  description = "ID of the ALB security group (if enabled)"
  value       = var.enable_load_balancer ? module.alb_security_group[0].security_group_id : null
}

# Deployment Information
output "deployment_summary" {
  description = "Summary of the deployed infrastructure"
  value = {
    project_name       = var.project_name
    environment        = var.environment
    vpc_id            = module.vpc.vpc_id
    instance_type     = var.instance_type
    region            = var.aws_region
    load_balancer     = var.enable_load_balancer
    database_enabled  = false
  }
}
