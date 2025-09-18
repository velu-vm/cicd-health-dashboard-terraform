# Configure the AWS Provider
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Local values for common tags
locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# VPC Module
module "vpc" {
  source = "./modules/vpc"

  project_name = var.project_name
  vpc_cidr     = var.vpc_cidr

  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  enable_nat_gateway = var.enable_nat_gateway
  tags               = local.common_tags
}

# Security Group Module for Web Server
module "web_security_group" {
  source = "./modules/security-group"

  name         = "web"
  description  = "Security group for web server"
  vpc_id       = module.vpc.vpc_id
  project_name = var.project_name

  ingress_rules = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = var.ssh_allowed_cidrs
      description = "SSH access"
    },
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = var.http_allowed_cidrs
      description = "HTTP access"
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = var.https_allowed_cidrs
      description = "HTTPS access"
    }
  ]

  tags = local.common_tags
}

# Security Group Module for ALB (Optional - only if you want load balancer)
module "alb_security_group" {
  count = var.enable_load_balancer ? 1 : 0

  source = "./modules/security-group"

  name         = "alb"
  description  = "Security group for Application Load Balancer"
  vpc_id       = module.vpc.vpc_id
  project_name = var.project_name

  ingress_rules = [
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
      description = "HTTP access from internet"
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
      description = "HTTPS access from internet"
    }
  ]

  tags = local.common_tags
}

# Application Load Balancer Module (Optional)
module "alb" {
  count = var.enable_load_balancer ? 1 : 0

  source = "./modules/alb"

  project_name = var.project_name
  environment  = var.environment

  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.public_subnet_ids
  security_group_ids = [module.alb_security_group[0].security_group_id]

  # Target group configuration
  backend_port               = 8000
  backend_health_check_path  = "/health"
  
  # SSL configuration
  certificate_arn = var.ssl_certificate_arn

  tags = local.common_tags

  depends_on = [module.vpc, module.alb_security_group]
}

# EC2 Module for Application Server
module "app_server" {
  source = "./modules/ec2"

  name         = "app-server"
  ami_id       = var.ami_id
  instance_type = var.instance_type
  subnet_id    = module.vpc.public_subnet_ids[0]
  security_group_ids = [module.web_security_group.security_group_id]

  project_name = var.project_name
  environment  = var.environment

  # Key pair configuration
  create_key_pair  = var.create_key_pair
  public_key       = var.public_key
  existing_key_name = var.existing_key_name

  # Storage configuration
  root_volume_type = var.root_volume_type
  root_volume_size = var.root_volume_size
  encrypt_root_volume = var.encrypt_root_volume

  # Additional EBS volumes
  additional_ebs_volumes = var.additional_ebs_volumes

  # Monitoring and security
  enable_monitoring = var.enable_monitoring
  enforce_imdsv2    = var.enforce_imdsv2

  # User data with template rendering (no database)
  user_data = templatefile("${path.module}/modules/ec2/user-data.tpl", {
    project_name = var.project_name
    db_host      = ""
    db_port      = ""
    db_name      = ""
    db_user      = ""
    db_password  = ""
    github_repo  = var.github_repo
    github_token = var.github_token
  })

  tags = local.common_tags

  depends_on = [module.vpc, module.web_security_group]
}

# ALB Target Group Attachment (only if ALB is enabled)
resource "aws_lb_target_group_attachment" "app_server" {
  count = var.enable_load_balancer ? 1 : 0

  target_group_arn = module.alb[0].backend_target_group_arn
  target_id        = module.app_server.instance_id
  port             = 8000

  depends_on = [module.alb, module.app_server]
}
