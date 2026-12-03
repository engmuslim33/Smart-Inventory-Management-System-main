variable "aws_region" {
  description = "AWS region used for the Kubernetes infrastructure"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name prefix for AWS resources"
  type        = string
  default     = "smart-inventory"
}

variable "vpc_cidr" {
  description = "CIDR block for the Kubernetes VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDR blocks"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "availability_zones" {
  description = "Availability zones used by the cluster"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "admin_cidr" {
  description = "Single public IPv4 address allowed to connect through SSH"
  type        = string

  validation {
    condition = (
      can(cidrnetmask(var.admin_cidr)) &&
      endswith(var.admin_cidr, "/32")
    )
    error_message = "admin_cidr must be a valid single IPv4 address with /32."
  }
}

variable "master_instance_type" {
  description = "EC2 instance type for the Kubernetes control plane"
  type        = string
  default     = "t3.medium"
}

variable "worker_instance_type" {
  description = "EC2 instance type for Kubernetes workers"
  type        = string
  default     = "t3.medium"
}

variable "worker_count" {
  description = "Number of Kubernetes worker nodes"
  type        = number
  default     = 2

  validation {
    condition     = var.worker_count >= 1 && var.worker_count <= 5
    error_message = "worker_count must be between 1 and 5."
  }
}

variable "ssh_key_name" {
  description = "AWS EC2 key pair name"
  type        = string
  default     = "smart-inventory-k8s-key"
}

variable "ssh_public_key_path" {
  description = "Local path to the SSH public key"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "ssh_private_key_path" {
  description = "Local private key path used by Ansible"
  type        = string
  default     = "~/.ssh/id_rsa"
}

variable "ssh_user" {
  description = "SSH user for the Ubuntu EC2 instances"
  type        = string
  default     = "ubuntu"
}

variable "ingress_node_port" {
  description = "NodePort used by ingress-nginx behind the AWS ALB"
  type        = number
  default     = 30080
}
