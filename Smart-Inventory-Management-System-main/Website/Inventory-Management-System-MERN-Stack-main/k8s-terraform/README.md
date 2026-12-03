# Kubernetes Infrastructure with Terraform

Terraform creates the AWS infrastructure: VPC, subnets, security groups, EC2 control plane, worker nodes, ALB and the generated Ansible inventory.

Kubernetes installation is handled by Ansible.

Usage:
1. Copy terraform.tfvars.example to terraform.tfvars.
2. Run terraform init -upgrade.
3. Run terraform fmt -recursive.
4. Run terraform validate.
5. Run terraform plan and terraform apply.

Terraform state, .terraform, plans and real tfvars files must not be committed.
