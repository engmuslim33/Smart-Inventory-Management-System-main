#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REGISTRY_USER="${REGISTRY_USER:-elwany}"
IMAGE_TAG="${IMAGE_TAG:-1.1.0}"

for service in \
  auth-service \
  product-service \
  order-service \
  inventory-service \
  statistics-service \
  api-gateway
do
  image="$REGISTRY_USER/ims-$service:$IMAGE_TAG"
  docker build -t "$image" "$PROJECT_DIR/Backend/$service"
  docker push "$image"
done

echo "Backend monitoring images pushed with tag $IMAGE_TAG."
