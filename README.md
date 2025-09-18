# CI/CD Health Dashboard - Terraform Infrastructure (Modules-Based)

This Terraform configuration provisions AWS infrastructure for a CI/CD health dashboard application using a modular architecture for better organization and reusability.

## Architecture

- **VPC Module**: Custom VPC with multiple public and private subnets
- **Security Group Module**: Configurable security groups with dynamic rules
- **EC2 Module**: Ubuntu 22.04 LTS (t3.micro) instances with flexible configuration
- **Internet Gateway**: Provides internet access to the public subnets
- **NAT Gateway**: Optional NAT Gateway for private subnet internet access
- **Route Tables**: Automated routing configuration for public and private subnets

## Module Structure

```
modules/
├── vpc/                 # VPC, subnets, IGW, NAT Gateway, route tables
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
├── security-group/      # Security groups with dynamic rules
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
└── ec2/                 # EC2 instances with flexible configuration
    ├── main.tf
    ├── variables.tf
    └── outputs.tf
```

## Prerequisites

1. AWS CLI configured with appropriate credentials
2. Terraform >= 1.0 installed
3. SSH key pair (either existing or create new one)

## Quick Start

1. **Clone and navigate to the directory**:
   ```bash
   cd cicd-health-dashboard-terraform
   ```

2. **Copy the example variables file**:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

3. **Edit terraform.tfvars** with your specific values:
   - Set your SSH public key
   - Adjust any other variables as needed

4. **Initialize Terraform**:
   ```bash
   terraform init
   ```

5. **Plan the deployment**:
   ```bash
   terraform plan
   ```

6. **Apply the configuration**:
   ```bash
   terraform apply
   ```

7. **Access your instance**:
   - SSH: Use the output command provided
   - Web: Visit the web URL from the outputs

## Key Features

- **Modular Architecture**: Clean separation of concerns with reusable modules
- **Multi-AZ Support**: Multiple subnets across availability zones
- **Flexible Security**: Dynamic security group rules with configurable CIDR blocks
- **Scalable Design**: Easy to add more instances or modify configurations
- **Security Best Practices**: IMDSv2 enforcement, encrypted volumes, proper tagging
- **Monitoring**: Optional detailed monitoring and CloudWatch integration
- **Flexible Key Management**: Support for both new and existing key pairs
- **User Data**: Automatic web server setup with nginx
- **NAT Gateway**: Optional NAT Gateway for private subnet internet access

## Outputs

After successful deployment, you'll get:
- **VPC Information**: VPC ID, CIDR blocks, ARN
- **Subnet Information**: Public and private subnet IDs and CIDR blocks
- **Gateway Information**: Internet Gateway and NAT Gateway details
- **Security Group Information**: Security group IDs and ARNs
- **EC2 Information**: Instance IDs, IP addresses, DNS names, state
- **Connection Information**: SSH commands and web URLs
- **Volume Information**: Root volume IDs and additional volume details

## Module Benefits

- **Reusability**: Modules can be reused across different environments
- **Maintainability**: Changes to modules affect all instances using them
- **Testing**: Individual modules can be tested in isolation
- **Scalability**: Easy to add more instances or modify configurations
- **Organization**: Clear separation of concerns and responsibilities

## Cleanup

To destroy all resources:
```bash
terraform destroy
```

## File Structure

```
cicd-health-dashboard-terraform/
├── main.tf                    # Main configuration using modules
├── variables.tf               # Root module variables
├── outputs.tf                 # Root module outputs
├── versions.tf                # Terraform and provider constraints
├── terraform.tfvars.example   # Example variable values
├── README.md                  # This documentation
└── modules/
    ├── vpc/                   # VPC module
    ├── security-group/        # Security group module
    └── ec2/                   # EC2 module
```

## Security Notes

- Security groups allow SSH, HTTP, and HTTPS from configurable CIDR blocks
- For production use, restrict SSH access to specific IP ranges
- EC2 instances are in public subnets for easy access
- Consider using a bastion host for production deployments
- IMDSv2 is enforced by default for enhanced security
- All volumes are encrypted by default
