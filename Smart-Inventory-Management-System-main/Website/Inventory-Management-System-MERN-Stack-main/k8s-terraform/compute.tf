resource "aws_key_pair" "k8s" {
  key_name   = var.ssh_key_name
  public_key = file(pathexpand(var.ssh_public_key_path))

  tags = {
    Name    = var.ssh_key_name
    Project = var.project_name
  }
}

resource "aws_instance" "master" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.master_instance_type
  subnet_id                   = aws_subnet.public[0].id
  associate_public_ip_address = true
  key_name                    = aws_key_pair.k8s.key_name
  vpc_security_group_ids      = [aws_security_group.k8s_nodes.id]

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = {
    Name    = "${var.project_name}-master"
    Role    = "control-plane"
    Project = var.project_name
  }
}

resource "aws_instance" "workers" {
  count = var.worker_count

  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.worker_instance_type
  subnet_id                   = aws_subnet.public[count.index % length(aws_subnet.public)].id
  associate_public_ip_address = true
  key_name                    = aws_key_pair.k8s.key_name
  vpc_security_group_ids      = [aws_security_group.k8s_nodes.id]

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = {
    Name    = "${var.project_name}-worker-${count.index + 1}"
    Role    = "worker"
    Project = var.project_name
  }
}

resource "aws_lb_target_group_attachment" "workers" {
  count = var.worker_count

  target_group_arn = aws_lb_target_group.k8s_ingress.arn
  target_id        = aws_instance.workers[count.index].id
  port             = var.ingress_node_port
}

resource "local_file" "ansible_inventory" {
  filename        = "${path.module}/../ansible/inventory.generated.ini"
  file_permission = "0600"

  content = <<-EOT
[control_plane]
k8s-master ansible_host=${aws_instance.master.public_ip} node_private_ip=${aws_instance.master.private_ip}

[workers]
%{for index, worker in aws_instance.workers~}
k8s-worker-${index + 1} ansible_host=${worker.public_ip} node_private_ip=${worker.private_ip}
%{endfor~}

[k8s_cluster:children]
control_plane
workers

[k8s_cluster:vars]
ansible_user=${var.ssh_user}
ansible_ssh_private_key_file=${pathexpand(var.ssh_private_key_path)}
ansible_python_interpreter=/usr/bin/python3
ingress_http_node_port=${var.ingress_node_port}
EOT
}
