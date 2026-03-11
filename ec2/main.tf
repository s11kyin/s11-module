# Security Group for Public EC2 (Bastion Host)
resource "aws_security_group" "public_ec2" {
  name_prefix = "${var.environment}-public-ec2-sg-"
  description = "Security group for public EC2 instance (Bastion Host)"
  vpc_id      = var.vpc_id

  # Allow SSH from local machine only
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.local_ip]
    description = "SSH from local machine"
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = {
    Name        = "${var.environment}-public-ec2-sg"
    Environment = var.environment
    Type        = "Public"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Security Group for Private EC2
resource "aws_security_group" "private_ec2" {
  name_prefix = "${var.environment}-private-ec2-sg-"
  description = "Security group for private EC2 instance"
  vpc_id      = var.vpc_id

  # Allow SSH only from public EC2 instance
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.public_ec2.id]
    description     = "SSH from bastion host"
  }

  # Allow all outbound traffic (for NAT Gateway access)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic via NAT Gateway"
  }

  tags = {
    Name        = "${var.environment}-private-ec2-sg"
    Environment = var.environment
    Type        = "Private"
    ManagedBy   = "Terraform"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Public EC2 Instance (Bastion Host)
resource "aws_instance" "public" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.public_subnet_id
  key_name                    = var.key_name
  vpc_security_group_ids      = [aws_security_group.public_ec2.id]
  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true
    encrypted             = true
  }

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              echo "Bastion host configured successfully by s11kyin" > /home/ec2-user/bastion-ready.txt
              chown ec2-user:ec2-user /home/ec2-user/bastion-ready.txt
              EOF

  tags = {
    Name        = "${var.environment}-public-ec2-bastion"
    Environment = var.environment
    Type        = "Bastion"
    Role        = "Bastion Host"
    ManagedBy   = "Terraform"
  }
}

# Private EC2 Instance
resource "aws_instance" "private" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.private_subnet_id
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.private_ec2.id]

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true
    encrypted             = true
  }

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              echo "Private instance configured successfully by s11kyin" > /home/ec2-user/private-ready.txt
              chown ec2-user:ec2-user /home/ec2-user/private-ready.txt
              EOF

  tags = {
    Name        = "${var.environment}-private-ec2"
    Environment = var.environment
    Type        = "Private"
    Role        = "Application Server"
    ManagedBy   = "Terraform"
  }
}
