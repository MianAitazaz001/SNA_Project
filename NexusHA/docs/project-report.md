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
