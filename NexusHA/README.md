# NexusHA
## Multi-Site Automated and Highly Available Kubernetes Platform

Project Components:
- Simulated Multi-Site Network
- Linux Network Routing
- Kubernetes using K3s
- Infrastructure Automation using Ansible
- Automated Application Deployment
- High Availability and Recovery Simulation
- Monitoring and Logging
- Backup and Disaster Recovery
- Automated Self-Healing Operations

## Self-Healing Operations

The platform includes automated multi-layer self-healing across networking, K3s, and Kubernetes workloads:

- **Kubernetes Self-Healing Manifests:**
  - `kubernetes/nginx-deployment.yaml`: Configured with `RollingUpdate` (`maxUnavailable: 0`), `restartPolicy: Always`, CPU/memory resource limits, and `startupProbe` / `readinessProbe` / `livenessProbe`.
  - `kubernetes/nginx-pdb.yaml`: `PodDisruptionBudget` (`minAvailable: 1`) to protect availability during disruptions.
- **Automated Watchdog Script (`scripts/self-heal.sh`):**
  - Verifies `site-a`, `site-b`, and `nexus-router` namespaces and ICMP connectivity (`10.10.1.10` <-> `10.20.1.10`), rebuilding the network if down.
  - Checks `k3s` service and API readiness, restarting `k3s` if inactive.
  - Detects and removes unhealthy pods (`CrashLoopBackOff`, `Error`, `ImagePullBackOff`, `Unknown`, `Evicted`) and restores desired replica counts.
  - Probes the NodePort endpoint (`http://127.0.0.1:30080/`) and triggers a rolling restart if unresponsive.
- **Ansible Self-Healing Playbook (`ansible/self-healing.yml`):**
  ```bash
  cd ansible
  ansible-playbook self-healing.yml
  ```
- **Systemd Timer (`systemd/nexusha-self-heal.service`, `systemd/nexusha-self-heal.timer`):**
  - Runs `scripts/self-heal.sh` automatically every minute.
- **Failure Simulation & Verification (`scripts/test-self-healing.sh`):**
  ```bash
  sudo bash scripts/test-self-healing.sh
  ```
