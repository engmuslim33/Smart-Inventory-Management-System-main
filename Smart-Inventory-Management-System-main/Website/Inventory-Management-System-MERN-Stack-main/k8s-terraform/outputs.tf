output "master_public_ip" {
  description = "Public IP used by Ansible and SSH to reach the control plane"
  value       = aws_instance.master.public_ip
}

output "master_private_ip" {
  description = "Private IP used for internal Kubernetes communication"
  value       = aws_instance.master.private_ip
}

output "worker_public_ips" {
  description = "Public IP addresses used by Ansible to reach worker nodes"
  value       = aws_instance.workers[*].public_ip
}

output "worker_private_ips" {
  description = "Private IP addresses used inside the Kubernetes cluster"
  value       = aws_instance.workers[*].private_ip
}

output "alb_dns_name" {
  description = "Public DNS name of the application load balancer"
  value       = aws_lb.main.dns_name
}

output "ansible_inventory_file" {
  description = "Generated Ansible inventory file"
  value       = local_file.ansible_inventory.filename
}
