#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NAMESPACE="nexusha"
DEPLOYMENT="nginx"

echo "=== NexusHA Self-Healing Failure Simulation ==="

echo "[1/4] Initial Pod Status:"
k3s kubectl get pods -n "$NAMESPACE" -l app=nginx -o wide

TARGET_POD=$(k3s kubectl get pods -n "$NAMESPACE" -l app=nginx -o jsonpath='{.items[0].metadata.name}')
if [ -z "$TARGET_POD" ]; then
    echo "ERROR: No nginx pods found in namespace '$NAMESPACE'."
    exit 1
fi

echo "[2/4] Simulating pod failure by deleting pod: $TARGET_POD"
START_TIME=$(date +%s)
k3s kubectl delete pod "$TARGET_POD" -n "$NAMESPACE"

echo "[3/4] Waiting for Kubernetes self-healing to restore desired replicas..."
k3s kubectl rollout status "deployment/$DEPLOYMENT" -n "$NAMESPACE" --timeout=120s

END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))

echo "[4/4] Post-Recovery Pod Status (recovered in ${ELAPSED}s):"
k3s kubectl get pods -n "$NAMESPACE" -l app=nginx -o wide

echo "=== Running Full Self-Healing Verification ==="
bash "$SCRIPT_DIR/self-heal.sh"
