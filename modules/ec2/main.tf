# Data source for AMI
data "aws_ami" "ubuntu" {
  count = var.ami_id == "" ? 1 : 0

  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Key Pair (optional - you can use existing key pair)
resource "aws_key_pair" "main" {
  count = var.create_key_pair ? 1 : 0

  key_name   = "${var.project_name}-${var.name}-key"
  public_key = var.public_key

  tags = merge(var.tags, {
    Name = "${var.project_name}-${var.name}-key"
  })
}

# EC2 Instance
resource "aws_instance" "main" {
  ami                    = var.ami_id != "" ? var.ami_id : data.aws_ami.ubuntu[0].id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = var.security_group_ids
  key_name               = var.create_key_pair ? aws_key_pair.main[0].key_name : var.existing_key_name

  # Enable detailed monitoring
  monitoring = var.enable_monitoring

  # Root volume configuration
  root_block_device {
    volume_type           = var.root_volume_type
    volume_size           = var.root_volume_size
    delete_on_termination = true
    encrypted             = var.encrypt_root_volume

    tags = merge(var.tags, {
      Name = "${var.project_name}-${var.name}-root-volume"
    })
  }

  # Additional EBS volumes
  dynamic "ebs_block_device" {
    for_each = var.additional_ebs_volumes
    content {
      device_name           = ebs_block_device.value.device_name
      volume_type           = ebs_block_device.value.volume_type
      volume_size           = ebs_block_device.value.volume_size
      encrypted             = ebs_block_device.value.encrypted
      delete_on_termination = ebs_block_device.value.delete_on_termination
    }
  }

  # User data script
  user_data = var.user_data

  # Instance metadata options
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = var.enforce_imdsv2 ? "required" : "optional"
  }

  tags = merge(var.tags, {
    Name        = "${var.project_name}-${var.name}"
    Environment = var.environment
    Project     = var.project_name
  })
}

