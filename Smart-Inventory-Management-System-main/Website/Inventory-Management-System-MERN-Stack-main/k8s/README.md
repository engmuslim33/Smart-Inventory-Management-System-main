# Smart Inventory on Kubernetes

## Architecture

- Terraform provisions infrastructure; Ansible prepares Kubernetes and Helm.
- Application workloads run in namespace `smart-inventory`.
- The Helm release `monitoring` of kube-prometheus-stack runs in namespace
  `monitoring`. It provides Prometheus, Grafana, node-exporter and
  kube-state-metrics.
- The application ServiceMonitor discovers each ready backend Pod via its
  Service, including additional replicas created by the HPA.
- Prometheus and Grafana use ephemeral storage for initial testing. Their data
  can be lost when Pods are replaced. Choose a suitable StorageClass and set
  persistence in Helm values before production.

The application MongoDB PVC is separate: it still requires the
`smart-inventory-storage` StorageClass backed by Local Path Provisioner.
Monitoring does not use that StorageClass.

## Prerequisites

You need a working cluster, kubectl access, Helm, Docker with registry access,
OpenSSL, Metrics Server, an ingress controller and Local Path Provisioner.
The existing `K8s_Prerequisites.sh` installs Local Path Provisioner and
Ingress-NGINX; coordinate this with your Ansible setup to avoid installing
duplicate controllers. It expects Metrics Server to be installed separately.

## Build and deploy the application

The backend images must contain the current metrics changes. Build and push them
to a registry accessible to your cluster:

    docker login
    REGISTRY_USER=elwany IMAGE_TAG=1.2.0 bash ./K8s_build_push_backend.sh

If you use a different registry account or tag, update the six image names in
the backend manifests to match. Ensure the frontend image is also available.
Use an immutable new tag for subsequent builds; updating an image under the
same tag does not by itself restart existing Pods.

    bash ./K8s_run.sh
    kubectl get pods,svc,ingress,pvc,hpa -n smart-inventory

The app is exposed through the existing ingress at `ims.local:30080`, when
using the provided ingress-controller configuration. Map that hostname to the
appropriate node IP. The deployment script creates `ims-secrets` if absent.

## Install monitoring

Use this section only if Ansible has not already installed kube-prometheus-stack.
If Ansible manages the release, apply [monitoring/values.yaml](monitoring/values.yaml)
through Ansible instead; do not create a second release.

    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo update
    helm search repo prometheus-community/kube-prometheus-stack --versions

Choose and pin a chart version compatible with your Kubernetes cluster:

    CHART_VERSION="REPLACE_WITH_CHART_VERSION"
    helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
      --namespace monitoring --create-namespace \
      --version "$CHART_VERSION" -f monitoring/values.yaml --wait

The values select ServiceMonitors labelled `release: monitoring` across
namespaces. If an existing stack uses different selectors, update its values
or the ServiceMonitor labels to match, while retaining the stack's own monitors.
The dashboard assumes the Grafana Prometheus datasource UID is `prometheus`.

Once the Operator and CRDs are ready, apply the application monitor and
dashboard:

    kubectl apply -f monitoring/servicemonitor.yaml
    kubectl apply -f monitoring/dashboard-configmap.yaml
    kubectl get servicemonitor -n smart-inventory

Access the services locally:

    kubectl port-forward -n monitoring svc/monitoring-kube-prometheus-prometheus 9090:9090
    kubectl port-forward -n monitoring svc/monitoring-grafana 3001:80

Run these commands in separate terminals. Open http://localhost:9090/targets
and http://localhost:3001. Service names assume the release name `monitoring`;
check `kubectl get svc -n monitoring` if your release differs. The generated
Grafana admin password can be retrieved by an authorized cluster administrator:

    kubectl get secret -n monitoring monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 --decode

Look for the **Smart Inventory Overview** dashboard and confirm all six
application Services have healthy targets. Multiple replicas result in multiple
targets. Request-rate and latency panels need application traffic and enough
scrape samples before displaying rates.

To inspect one endpoint directly:

    kubectl port-forward -n smart-inventory svc/api-gateway 4000:4000
    curl http://localhost:4000/metrics

## Migrating from the old standalone monitoring

The old standalone Kubernetes Prometheus/Grafana manifests are no longer part
of this directory or the application deploy script. Existing cluster resources
are not automatically removed or changed. Before enabling the new stack,
inventory any old Deployments, Services and PVCs in `smart-inventory` and
plan a migration with your cluster administrator. Preserve or back up data as
needed; deleting a Deployment does not migrate dashboards or history.

The Compose monitoring files under `../monitoring` are for local Docker
Compose only and are not deployed by Kubernetes. Stopping or starting the
application scripts does not manage the separate monitoring release.
