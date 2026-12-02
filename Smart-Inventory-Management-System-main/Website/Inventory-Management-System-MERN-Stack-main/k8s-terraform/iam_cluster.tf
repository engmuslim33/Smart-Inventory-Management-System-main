resource "random_string" "token_id" {
  length  = 6
  special = false
  upper   = false
}

resource "random_string" "token_secret" {
  length  = 16
  special = false
  upper   = false
}

locals {
  k8s_token = "${random_string.token_id.result}.${random_string.token_secret.result}"
}

resource "aws_key_pair" "k8s_key" {
  key_name   = "k8s-lab-key"
  public_key = file("C:/Users/HP/.ssh/id_rsa.pub")
}

resource "aws_instance" "k8s_master" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.medium"
  subnet_id              = aws_subnet.public_a.id
  vpc_security_group_ids = [aws_security_group.k8s_nodes_sg.id]
  key_name               = aws_key_pair.k8s_key.key_name

  user_data = replace(templatefile("${path.module}/scripts/master.sh", {
    k8s_token = local.k8s_token
  }), "\r\n", "\n")

  tags = { Name = "k8s-master" }
}

resource "aws_launch_template" "k8s_worker_lt" {
  name_prefix   = "k8s-worker-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = "t3.medium"
  key_name      = aws_key_pair.k8s_key.key_name

  vpc_security_group_ids = [aws_security_group.k8s_nodes_sg.id]

  user_data = base64encode(replace(templatefile("${path.module}/scripts/worker.sh", {
    k8s_token = local.k8s_token
    master_ip = aws_instance.k8s_master.private_ip
  }), "\r\n", "\n"))

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "k8s-worker" }
  }
}

resource "aws_autoscaling_group" "k8s_workers_asg" {
  depends_on          = [aws_instance.k8s_master]
  vpc_zone_identifier = [aws_subnet.public_a.id, aws_subnet.public_b.id]
  desired_capacity    = 2
  min_size            = 2
  max_size            = 3
  target_group_arns   = [aws_lb_target_group.k8s_tg.arn]

  launch_template {
    id      = aws_launch_template.k8s_worker_lt.id
    version = "$Latest"
  }
}

output "master_public_ip" {
  value = aws_instance.k8s_master.public_ip
}

output "alb_dns_name" {
  value = "http://${aws_lb.alb.dns_name}"
}
