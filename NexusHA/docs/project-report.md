# NexusHA
## Multi-Site Automated and Highly Available Kubernetes Platform

### 1. Project Overview
NexusHA is a simulated multi-site infrastructure platform developed using Ubuntu, Kubernetes, Linux networking, and Ansible. It demonstrates automated application deployment, network connectivity, self-healing, load balancing, and resource monitoring.

### 2. Project Objectives
- Simulate communication between two network sites.
- Deploy applications using Kubernetes.
- Automate deployment using Ansible.
- Demonstrate Kubernetes self-healing.
- Configure application health probes.
- Monitor CPU and memory utilization.
- Automate network configuration using systemd.

### 3. Technologies Used
- Windows 11
- WSL2 Ubuntu 24.04 LTS
- Linux Network Namespaces
- Virtual Ethernet (veth)
- K3s Kubernetes
- Nginx
- Ansible
- Metrics Server
- Git and GitHub
- systemd

### 4. Network Architecture
Site A Network: 10.10.1.0/24
Site B Network: 10.20.1.0/24
Kubernetes Pod Network: 10.42.0.0/16
Kubernetes Service Network: 10.43.0.0/16

Linux network namespaces simulate two separate sites connected through a virtual router.

### 5. Kubernetes Deployment
Nginx is deployed in the nexusha namespace using a Kubernetes Deployment with two replicas.

A NodePort service exposes the application on port 30080.

### 6. Ansible Automation
Ansible automates:
- Network service management.
- System information checks.
- Nginx application deployment.
- Kubernetes rollout verification.

### 7. Self-Healing
Kubernetes automatically recreates deleted Nginx pods through the Deployment controller and maintains the desired replica count.

To extend self-healing beyond basic pod recreation, NexusHA implements a multi-layer self-healing architecture:
1. **Container & Pod Level (`kubernetes/nginx-deployment.yaml`, `kubernetes/nginx-pdb.yaml`):**
   - `startupProbe`, `readinessProbe`, and `livenessProbe` automatically detect stalled or unhealthy Nginx containers and trigger kubelet restarts.
   - Resource requests/limits prevent resource exhaustion, `RollingUpdate` (`maxUnavailable: 0`) ensures zero-downtime replacement, and `PodDisruptionBudget` (`minAvailable: 1`) prevents all replicas from being evicted simultaneously.
2. **Infrastructure & Workload Watchdog (`scripts/self-heal.sh` & `systemd/nexusha-self-heal.timer`):**
   - Periodically checks multi-site Linux network namespaces and `site-a` -> `site-b` ping connectivity, restarting `nexusha-network.service` or running `scripts/setup-network.sh` if a link fails.
   - Verifies the `k3s` systemd service and API server, restores missing Deployment/Service/PDB resources, deletes pods stuck in `CrashLoopBackOff`/`Error`/`ImagePullBackOff`/`Evicted`, restores replica drift, and probes `http://127.0.0.1:30080/`.
3. **Ansible Self-Healing Playbook (`ansible/self-healing.yml`):**
   - Automates end-to-end network, K3s, pod health, replica enforcement, and HTTP probe recovery via `ansible-playbook self-healing.yml`.
4. **Automated Failure Testing (`scripts/test-self-healing.sh`):**
   - Deletes an active Nginx pod, measures recovery time until `2/2` replicas are ready, and runs the full self-healing verification suite.

### 8. Load Balancing
The Kubernetes Service distributes incoming connections between the available Nginx pods.

### 9. Health Monitoring
Readiness and liveness probes monitor the health of Nginx containers.

Metrics Server provides CPU and memory utilization information for Kubernetes nodes and pods.

### 10. Network Automation
A systemd service automatically configures the simulated multi-site network.

The virtual router enables communication between Site A and Site B.

### 11. Failure Testing
Pod deletion was performed to demonstrate automatic recovery and replica maintenance.

Connectivity was tested between both simulated sites using ICMP ping.

### 12. Limitations
The implementation uses WSL2 Ubuntu with a single-node K3s cluster.

Site A and Site B are simulated using Linux network namespaces. They are not independent physical sites or separate Kubernetes nodes.

Therefore, this project demonstrates simulated multi-site networking and Kubernetes self-healing, not production-grade multi-node high availability.

### 13. Conclusion
NexusHA demonstrates infrastructure automation, simulated multi-site networking, Kubernetes application deployment, load balancing, self-healing, health monitoring, and resource utilization monitoring.
