# EC2 Instance Information
output "instance_id" {
  description = "ID of the EC2 instance"
  value       = aws_instance.main.id
}

output "instance_arn" {
  description = "ARN of the EC2 instance"
  value       = aws_instance.main.arn
}

output "instance_public_ip" {
  description = "Public IP address of the EC2 instance"
  value       = aws_instance.main.public_ip
}

output "instance_private_ip" {
  description = "Private IP address of the EC2 instance"
  value       = aws_instance.main.private_ip
}

output "instance_public_dns" {
  description = "Public DNS name of the EC2 instance"
  value       = aws_instance.main.public_dns
}

output "instance_private_dns" {
  description = "Private DNS name of the EC2 instance"
  value       = aws_instance.main.private_dns
}

output "instance_state" {
  description = "State of the EC2 instance"
  value       = aws_instance.main.instance_state
}

output "instance_availability_zone" {
  description = "Availability zone of the EC2 instance"
  value       = aws_instance.main.availability_zone
}

# Key Pair Information
output "key_pair_name" {
  description = "Name of the key pair (if created)"
  value       = var.create_key_pair ? aws_key_pair.main[0].key_name : null
}

# Root Volume Information
output "root_volume_id" {
  description = "ID of the root volume"
  value       = aws_instance.main.root_block_device[0].volume_id
}

# Connection Information
output "ssh_connection_command" {
  description = "SSH command to connect to the instance"
  value = var.create_key_pair ? "ssh -i ${aws_key_pair.main[0].key_name}.pem ubuntu@${aws_instance.main.public_ip}" : "ssh -i <your-key>.pem ubuntu@${aws_instance.main.public_ip}"
}

output "web_url" {
  description = "URL to access the web server (if applicable)"
  value       = aws_instance.main.public_ip != "" ? "http://${aws_instance.main.public_ip}" : null
}

