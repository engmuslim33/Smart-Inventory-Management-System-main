# Kubernetes Configuration with Ansible

Ansible installs Containerd, kubeadm, kubelet, kubectl, Calico, ingress-nginx and Local Path Provisioner.

Usage:
1. Run ansible-galaxy collection install -r requirements.yml.
2. Run ansible all -m ping.
3. Run ansible-playbook --syntax-check site.yml.
4. Run ansible-playbook site.yml.

The application is deployed later using Kubernetes manifests and GitHub Actions.
