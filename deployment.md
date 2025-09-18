# CI/CD Health Dashboard - Deployment Guide

This guide will walk you through deploying your CI/CD Health Dashboard to AWS using Terraform Infrastructure-as-Code.

## 🏗️ Infrastructure Overview

The Terraform configuration deploys a simplified, cost-effective environment:

- **VPC**: Custom VPC with public and private subnets across multiple AZs
- **EC2 Instance**: Application server with auto-deployment
- **Security Groups**: Properly configured network security
- **Auto-Deployment**: Docker containers deployed automatically via user data
- **File Storage**: Application uses local file storage (no database required)
- **Application Load Balancer**: Optional ALB for high availability (disabled by default)

## 📋 Prerequisites

### 1. AWS Setup
```bash
# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configure AWS credentials
aws configure
```

### 2. Terraform Setup
```bash
# Install Terraform
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/

# Verify installation
terraform version
```

### 3. SSH Key Pair
Generate an SSH key pair for EC2 access:
```bash
ssh-keygen -t rsa -b 4096 -C "your-email@example.com" -f ~/.ssh/cicd-dashboard-key
```

## 🚀 Deployment Steps

### Step 1: Clone and Prepare Configuration

```bash
# Navigate to your project directory
cd cicd-health-dashboard-terraform

# Copy example variables
cp terraform.tfvars.example terraform.tfvars
```

### Step 2: Configure Variables

Edit `terraform.tfvars` with your specific configuration:

```hcl
# terraform.tfvars

# AWS Configuration
aws_region = "ap-south-1"

# Project Configuration
project_name = "cicd-health-dashboard"
environment  = "production"  # or "dev", "staging"

# VPC Configuration
vpc_cidr = "10.0.0.0/16"
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.10.0/24", "10.0.20.0/24"]

# Security Configuration (restrict for production)
ssh_allowed_cidrs   = ["YOUR_IP_ADDRESS/32"]  # Replace with your IP
http_allowed_cidrs  = ["0.0.0.0/0"]
https_allowed_cidrs = ["0.0.0.0/0"]

# EC2 Configuration
instance_type = "t3.micro"  # Free tier eligible

# SSH Key Configuration
create_key_pair = true
public_key      = "ssh-rsa AAAAB3NzaC1yc2E... YOUR_PUBLIC_KEY_HERE"

# Load Balancer Configuration (optional)
enable_load_balancer = false  # Set to true for production/high availability

# Application Configuration (optional)
github_repo  = "your-username/cicd-health-dashboard"
github_token = "ghp_your_github_token_here"  # For private repos
```

### Step 3: Initialize and Plan

```bash
# Initialize Terraform
terraform init

# Validate configuration
terraform validate

# Plan deployment (review what will be created)
terraform plan
```

### Step 4: Deploy Infrastructure

```bash
# Apply the configuration
terraform apply

# Type 'yes' to confirm when prompted
```

**Deployment Time**: Approximately 10-15 minutes

### Step 5: Verify Deployment

```bash
# Get deployment outputs
terraform output

# Check application URLs
terraform output application_url
terraform output direct_server_url
```

## 📊 Post-Deployment Verification

### 1. Check Application Health

```bash
# Get the application URL
APP_URL=$(terraform output -raw application_url)

# Check if application is responding
curl -f $APP_URL/health

# Check frontend
curl -f $APP_URL
```

### 2. SSH into Server (if needed)

```bash
# Get SSH command
terraform output ssh_connection_command

# Or manually
SSH_CMD=$(terraform output -raw ssh_connection_command)
eval $SSH_CMD
```

### 3. Monitor Application Logs

```bash
# SSH into the server first, then:
sudo docker-compose -f /opt/cicd-health-dashboard/docker-compose.yml logs -f
```

## 🔧 Application Configuration

### Environment Variables

The application is automatically configured with:

- **File Storage**: Uses local file storage for data persistence
- **Docker**: Application runs in containers
- **Nginx**: Serves frontend and proxies API calls
- **Health Checks**: Configured for monitoring
- **Data Directory**: `/opt/cicd-health-dashboard/data` for persistent storage

### Manual Configuration (if needed)

```bash
# SSH into the server
ssh -i ~/.ssh/cicd-dashboard-key ubuntu@<PUBLIC_IP>

# Navigate to application directory
cd /opt/cicd-health-dashboard

# Update configuration
sudo nano .env

# Restart services
sudo systemctl restart cicd-health-dashboard
```

## 🗂️ File Structure

```
cicd-health-dashboard-terraform/
├── main.tf                    # Main configuration
├── variables.tf               # Input variables
├── outputs.tf                 # Output values
├── versions.tf                # Version constraints
├── terraform.tfvars           # Your configuration
├── deployment.md              # This guide
└── modules/
    ├── vpc/                   # VPC module
    ├── security-group/        # Security group module
    ├── rds/                   # Database module
    ├── alb/                   # Load balancer module
    └── ec2/                   # EC2 module
```

## 🔍 Troubleshooting

### Common Issues

1. **Application Not Starting**
   ```bash
   # SSH into server and check logs
   sudo journalctl -u cicd-health-dashboard -f
   
   # Check Docker containers
   sudo docker-compose ps
   sudo docker-compose logs
   ```

2. **Data Persistence Issues**
   ```bash
   # Check data directory permissions
   ls -la /opt/cicd-health-dashboard/data
   
   # Fix permissions if needed
   sudo chown -R ubuntu:ubuntu /opt/cicd-health-dashboard/data
   ```

3. **Health Check Failing**
   ```bash
   # Test health endpoint directly
   curl http://$(terraform output -raw app_server_public_ip):8000/health
   
   # Check if ALB is enabled and test ALB health
   if [ "$(terraform output -raw enable_load_balancer)" = "true" ]; then
     curl http://$(terraform output -raw alb_dns_name)/health
   fi
   ```

### Useful Commands

```bash
# View all outputs
terraform output

# Refresh state
terraform refresh

# View infrastructure graph
terraform graph | dot -Tsvg > infrastructure.svg

# Destroy infrastructure (careful!)
terraform destroy
```

## 🔐 Security Considerations

### Production Deployment

1. **Restrict SSH Access**:
   ```hcl
   ssh_allowed_cidrs = ["YOUR_OFFICE_IP/32"]
   ```

2. **Use SSL Certificate**:
   ```hcl
   ssl_certificate_arn = "arn:aws:acm:region:account:certificate/cert-id"
   ```

3. **Enable Load Balancer for Production**:
   ```hcl
   enable_load_balancer = true
   ```

4. **Use Secrets Manager** (advanced):
   - Store GitHub tokens in AWS Secrets Manager
   - Update EC2 user data to retrieve secrets

## 🌟 AI Tools Used

This deployment was created using AI-native tools:

### ChatGPT/Claude
- Generated Terraform module structure
- Created comprehensive documentation
- Designed security best practices
- Automated deployment scripts

### Example Prompts Used
1. "Create a Terraform module for RDS PostgreSQL with security best practices"
2. "Generate user data script to deploy Docker containers automatically"
3. "Design ALB configuration for a web application with health checks"
4. "Create comprehensive deployment documentation"

## 📈 Monitoring and Maintenance

### CloudWatch Integration
```bash
# View EC2 metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/EC2 \
  --metric-name CPUUtilization \
  --dimensions Name=InstanceId,Value=$(terraform output -raw app_server_instance_id) \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average
```

### Regular Maintenance
```bash
# Update application
ssh ubuntu@$(terraform output -raw app_server_public_ip)
cd /opt/cicd-health-dashboard
git pull origin main
sudo docker-compose build --no-cache
sudo docker-compose up -d
```

## 🎯 Success Metrics

After successful deployment, you should have:

- ✅ Application accessible via public URL
- ✅ File-based data storage working
- ✅ Health checks passing
- ✅ SSL/TLS configured (if certificate provided)
- ✅ Logs available for monitoring
- ✅ Data persistence in `/opt/cicd-health-dashboard/data`
- ✅ Load balancer ready (if enabled)

## 📞 Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review Terraform logs: `terraform apply` output
3. Check AWS CloudTrail for API issues
4. Monitor CloudWatch logs
5. Verify security group configurations

---

**Note**: This infrastructure is designed for production use but starts with cost-optimized settings (t3.micro instances). Scale as needed based on your traffic requirements.
