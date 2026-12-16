#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="${NEXUSHA_ROOT:-$(dirname "$SCRIPT_DIR")}"
NAMESPACE="nexusha"
DEPLOYMENT="nginx"
DESIRED_REPLICAS=2
NODEPORT_URL="${NODEPORT_URL:-http://127.0.0.1:30080/}"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [SELF-HEAL] $*"
}

heal_network() {
    log "Checking multi-site network namespaces and connectivity..."
    if ! ip netns list | grep -q "^site-a" || ! ip netns list | grep -q "^site-b" || ! ip netns list | grep -q "^nexus-router"; then
        log "WARNING: One or more network namespaces missing. Attempting recovery..."
        systemctl restart nexusha-network.service 2>/dev/null || bash "$REPO_ROOT/scripts/setup-network.sh"
    fi

    if ! ip netns exec site-a ping -c 2 -W 2 10.20.1.10 >/dev/null 2>&1; then
        log "WARNING: Site A -> Site B connectivity failed. Rebuilding network..."
        systemctl restart nexusha-network.service 2>/dev/null || bash "$REPO_ROOT/scripts/setup-network.sh"
        ip netns exec site-a ping -c 2 -W 2 10.20.1.10 >/dev/null
        log "RECOVERED: Multi-site connectivity between 10.10.1.10 and 10.20.1.10 restored."
    else
        log "OK: Multi-site network connectivity is healthy."
    fi
}

heal_k3s_service() {
    log "Checking K3s control plane service..."
    if ! systemctl is-active --quiet k3s; then
        log "WARNING: k3s service is not active. Restarting k3s..."
        systemctl restart k3s
        sleep 5
    fi

    local retries=12
    until k3s kubectl get nodes >/dev/null 2>&1; do
        retries=$((retries - 1))
        if [ "$retries" -le 0 ]; then
            log "ERROR: K3s API did not become ready in time."
            return 1
        fi
        sleep 5
    done
    log "OK: K3s service and API server are healthy."
}

heal_kubernetes_workloads() {
    log "Checking Kubernetes workloads in namespace '$NAMESPACE'..."
    k3s kubectl get namespace "$NAMESPACE" >/dev/null 2>&1 || k3s kubectl create namespace "$NAMESPACE"

    if ! k3s kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" >/dev/null 2>&1; then
        log "WARNING: Deployment '$DEPLOYMENT' missing. Re-applying manifests..."
        k3s kubectl apply -f "$REPO_ROOT/kubernetes/nginx-deployment.yaml"
        k3s kubectl apply -f "$REPO_ROOT/kubernetes/nginx-service.yaml"
    fi

    if ! k3s kubectl get pdb nginx-pdb -n "$NAMESPACE" >/dev/null 2>&1; then
        log "WARNING: PodDisruptionBudget 'nginx-pdb' missing. Applying PDB..."
        k3s kubectl apply -f "$REPO_ROOT/kubernetes/nginx-pdb.yaml"
    fi

    local current_replicas
    current_replicas=$(k3s kubectl get deployment "$DEPLOYMENT" -n "$NAMESPACE" -o jsonpath='{.spec.replicas}')
    if [ "${current_replicas:-0}" -lt "$DESIRED_REPLICAS" ]; then
        log "WARNING: Deployment replicas drifted to ${current_replicas:-0}. Scaling back to $DESIRED_REPLICAS..."
        k3s kubectl scale deployment/"$DEPLOYMENT" -n "$NAMESPACE" --replicas="$DESIRED_REPLICAS"
    fi

    local unhealthy_pods
    unhealthy_pods=$(k3s kubectl get pods -n "$NAMESPACE" -l app=nginx --no-headers 2>/dev/null | awk '$3 ~ /CrashLoopBackOff|Error|ImagePullBackOff|ErrImagePull|Unknown|Evicted/ {print $1}')
    if [ -n "$unhealthy_pods" ]; then
        for pod in $unhealthy_pods; do
            log "WARNING: Deleting unhealthy pod '$pod' for automatic replacement..."
            k3s kubectl delete pod "$pod" -n "$NAMESPACE" --grace-period=5 --wait=false || true
        done
    fi

    k3s kubectl rollout status "deployment/$DEPLOYMENT" -n "$NAMESPACE" --timeout=120s
    log "OK: Deployment '$DEPLOYMENT' rollout is healthy."
}

heal_http_endpoint() {
    log "Probing Nginx NodePort endpoint at $NODEPORT_URL..."
    if ! curl -sf --max-time 5 "$NODEPORT_URL" >/dev/null 2>&1; then
        log "WARNING: Endpoint $NODEPORT_URL failed health probe. Triggering rollout restart..."
        k3s kubectl rollout restart "deployment/$DEPLOYMENT" -n "$NAMESPACE"
        k3s kubectl rollout status "deployment/$DEPLOYMENT" -n "$NAMESPACE" --timeout=120s
        curl -sf --max-time 5 "$NODEPORT_URL" >/dev/null
        log "RECOVERED: Endpoint $NODEPORT_URL is responding again."
    else
        log "OK: Endpoint $NODEPORT_URL returned HTTP 200."
    fi
}

main() {
    log "Starting NexusHA self-healing check..."
    heal_network
    heal_k3s_service
    heal_kubernetes_workloads
    heal_http_endpoint
    log "NexusHA self-healing cycle completed successfully."
}

main "$@"
