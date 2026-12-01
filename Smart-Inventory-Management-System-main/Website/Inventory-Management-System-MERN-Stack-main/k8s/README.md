# Smart Inventory Management - Kubernetes

This directory deploys the Smart Inventory microservices on Kubernetes.

## Components

- MongoDB 7 with persistent storage
- Auth, Product, Order, Inventory and Statistics services
- API Gateway
- Nginx Frontend and Ingress
- Horizontal Pod Autoscalers
- Prometheus metrics collection and persistent time-series storage
- Grafana with a pre-provisioned Prometheus datasource and IMS dashboard

## Prerequisites

- Kubernetes cluster and kubectl
- Helm 3
- Metrics Server
- Internet access for images and Helm charts

Install cluster prerequisites:

    ./K8s_Prerequisites.sh

This installs Local Path Provisioner and Ingress-NGINX as NodePort without creating an AWS Load Balancer.

## Deploy

Build and push the backend images containing the new /metrics endpoints:

    REGISTRY_USER=elwany IMAGE_TAG=1.1.0 ./K8s_build_push_monitoring.sh

If a different registry account is used, update the six backend image names in
03-auth-service.yaml through 08-api-gateway.yaml to match that account.

    ./K8s_run.sh

Verify the deployment:

    kubectl get pods,svc,ingress,pvc,hpa -n smart-inventory

Confirm all Prometheus targets are healthy:

    kubectl port-forward -n smart-inventory svc/prometheus 9090:9090

Then open http://localhost:9090/targets.

## Access

The Ingress hostname is `ims.local`. Map a Kubernetes node IP to `ims.local` in the client hosts file, allow TCP port 30080 from the client IP, then open:

    http://ims.local:30080

Access Grafana from an administrator machine:

    kubectl port-forward -n smart-inventory svc/grafana 3001:3000

Open http://localhost:3001. The username is admin. K8s_run.sh prints the
generated password after deployment. It can also be retrieved later:

    kubectl get secret grafana-secrets -n smart-inventory -o jsonpath='{.data.admin-password}' | base64 --decode

Test from a cluster node:

    curl -I -H 'Host: ims.local' http://NODE_INTERNAL_IP:30080

## Health and Resources

Backend services use HTTP probes on `/health`. The frontend uses `/`. MongoDB uses TCP port 27017.

Application services request 50m CPU and 64Mi memory, with limits of 250m CPU and 256Mi memory.

MongoDB requests 100m CPU and 128Mi memory, with limits of 500m CPU and 512Mi memory.

## Autoscaling

Stateless services scale between 1 and 3 replicas at 70 percent average CPU utilization.

    kubectl get hpa -n smart-inventory

## Persistent Storage

MongoDB, Prometheus and Grafana use the smart-inventory-storage StorageClass.
Their PVC sizes are 1Gi, 2Gi and 1Gi respectively, with Retain reclaim policy.

## Stop and Start

Stop workloads while preserving services and MongoDB data:

    ./K8s_Stop.sh

Start workloads again:

    ./K8s_run.sh

## Secrets

`01-secret.example` is documentation only. `K8s_run.sh` creates the real `ims-secrets` Secret with a random JWT secret when it is missing.
