# Self-Healing Infrastructure for QR Scanner Application

## Table of Contents
- [Overview](#overview)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Detailed Setup](#detailed-setup)
- [Architecture](#architecture)
- [Monitoring Features](#monitoring-features)
- [Self-Healing Capabilities](#self-healing-capabilities)
- [Testing & Validation](#testing--validation)
- [Configuration](#configuration)
- [Troubleshooting](#troubleshooting)
- [Advanced Usage](#advanced-usage)

#  Project Credit
This project was completed as a task provided by **Elevate Labs**.


## Overview

This project implements a comprehensive self-healing infrastructure for the QR Scanner application using:
- **Prometheus** for metrics collection and alerting
- **Alertmanager** for intelligent alert routing
- **Ansible** for automated recovery procedures
- **Grafana** for visualization and dashboards
- **Flask Webhook Receiver** for automation orchestration

### Key Benefits
-  **Zero-downtime recovery** from service failures
-  **Automatic scaling** during high load periods
-  **Proactive alerting** before issues become critical
- **Real-time monitoring** with visual dashboards
-  **Comprehensive testing** suite for validation

---

##  Prerequisites

### System Requirements
- **OS**: Ubuntu 18.04+ or Debian 10+ (tested on Ubuntu 20.04)
- **RAM**: Minimum 4GB (8GB recommended)
- **Storage**: 10GB free space
- **Network**: Internet access for package downloads

### Required Software
The setup script will install these automatically:
- Docker & Docker Compose
- Python 3.8+
- Ansible
- curl, jq utilities

---

## ⚡ Quick Start

### 1. Download and Run Setup
```bash
# Clone or navigate to your QR Scanner project
cd qr-scanner-app/

# Create setup script
cat > setup.sh << 'EOF'
# [Paste the complete setup script from the artifacts above]
EOF

# Make executable and run
chmod +x setup.sh
./setup.sh
```

### 2. Restart Terminal Session
```bash
# CRITICAL: Log out and back in for Docker group permissions
exit
# Log back in via SSH or new terminal session
```

### 3. Deploy Everything
```bash
# Start QR Scanner application
docker-compose up -d --build

# Start monitoring infrastructure  
cd monitoring/
./start.sh

# Test self-healing capabilities
./scripts/test-self-healing.sh
```

### 4. Access Dashboards
- **QR Scanner**: http://localhost:3000
- **Prometheus**: http://localhost:9090
- **Grafana**: http://localhost:3001 (admin/admin123)
- **Alertmanager**: http://localhost:9093

---

##  Detailed Setup

### Project Structure After Setup
```
qr-scanner-app/
├── backend/
│   ├── app.py              # Your Flask backend
│   ├── metrics.py          # ← Added by setup script
│   └── requirements.txt    # ← Updated with prometheus_client
├── frontend/
├── docker-compose.yml      # ← Enhanced for monitoring
├── setup.sh               # ← Main setup script
└── monitoring/
    ├── prometheus/
    │   ├── prometheus.yml
    │   └── alert_rules.yml
    ├── alertmanager/
    │   ├── alertmanager.yml
    │   ├── webhook-receiver.py
    │   ├── Dockerfile
    │   └── requirements.txt
    ├── ansible/
    │   ├── inventory.yml
    │   └── playbooks/
    │       ├── restart-services.yml
    │       ├── optimize-resources.yml
    │       └── full-recovery.yml
    ├── scripts/
    │   └── test-self-healing.sh
    ├── docker-compose.yml
    ├── start.sh
    └── README.md
```

### Manual Setup Steps (Alternative to Script)

If you prefer manual setup:

#### 1. Install Dependencies
```bash
# Update system
sudo apt-get update

# Install Docker
sudo apt-get install -y docker.io docker-compose

# Install Python and Ansible
sudo apt-get install -y python3 python3-pip ansible

# Install Python packages
pip3 install flask requests prometheus-client

# Install Ansible collections
ansible-galaxy collection install community.docker
```

#### 2. Configure Docker Permissions
```bash
sudo usermod -aG docker $USER
# Log out and back in
```

#### 3. Create Configuration Files
Create each configuration file as shown in the main artifact, following this order:
1. Prometheus configuration (`monitoring/prometheus/prometheus.yml`)
2. Alert rules (`monitoring/prometheus/alert_rules.yml`)
3. Alertmanager config (`monitoring/alertmanager/alertmanager.yml`)
4. Webhook receiver (`monitoring/alertmanager/webhook-receiver.py`)
5. Ansible inventory and playbooks
6. Docker Compose files

---

## Architecture

```mermaid
graph TB
    A[QR Scanner App] --> B[Prometheus]
    B --> C[Alertmanager]
    C --> D[Webhook Receiver]
    D --> E[Ansible Playbooks]
    E --> F[Recovery Actions]
    F --> A
    
    B --> G[Grafana Dashboard]
    C --> H[Email/Slack Notifications]
    
    I[Node Exporter] --> B
    J[cAdvisor] --> B
    
    subgraph "Monitoring Stack"
        B
        C
        D
        G
    end
    
    subgraph "System Metrics"
        I
        J
    end
    
    subgraph "Automation Layer"
        E
        F
    end
```

### Data Flow
1. **Metrics Collection**: Prometheus scrapes metrics from QR Scanner services
2. **Alert Evaluation**: Prometheus evaluates alert rules every 15 seconds
3. **Alert Routing**: Alertmanager receives and routes alerts based on severity
4. **Automation Trigger**: Webhook receiver gets alerts and triggers appropriate Ansible playbooks
5. **Recovery Execution**: Ansible playbooks perform automated recovery actions
6. **Verification**: System verifies recovery success and logs results

---

## Monitoring Features

### Metrics Collected
- **Service Health**: Up/down status, response times
- **System Resources**: CPU, memory, disk usage
- **Application Metrics**: QR scans, generations, error rates
- **Container Stats**: Resource usage per container
- **Network**: Connection errors, latency

### Alert Categories

#### 🚨 Critical Alerts (30s response)
- **ServiceDown**: Service stops responding
- **DatabaseConnectionFailed**: Database connectivity issues
- **ContainerMemoryExhaustion**: Out of memory conditions

#### Warning Alerts (2m response)
- **HighCPUUsage**: CPU > 90%
- **HighMemoryUsage**: Memory > 85%
- **HighResponseTime**: Response time > 2 seconds
- **QRScanFailureRateHigh**: > 10% scan failures

#### Performance Alerts (1m response)
- **SlowDatabaseQueries**: Database performance degradation
- **NetworkConnectivityIssues**: Network problems

---

## Self-Healing Capabilities

### Automatic Recovery Actions

#### Level 1: Service Recovery
```bash
# When: Service goes down
# Action: Restart container
docker restart qr-backend
```

#### Level 2: Resource Optimization
```bash
# When: High CPU/Memory usage
# Actions:
- Clear system caches
- Optimize Docker containers
- Clean unused resources
- Restart services with optimized settings
```

#### Level 3: Performance Tuning
```bash
# When: Slow response times
# Actions:
- Clear application caches
- Optimize database connections
- Tune container resource limits
```

#### Level 4: Scaling (High Load)
```bash
# When: Sustained high load
# Actions:
- Launch additional service instances
- Update load balancer configuration
- Monitor resource distribution
```

#### Level 5: Full Recovery (Critical Failures)
```bash
# When: Multiple services fail
# Actions:
- Stop all related containers
- Clean system state
- Restart entire application stack
- Verify full functionality
```

### Recovery Decision Matrix

| Alert Type | Severity | Response Time | Action |
|------------|----------|---------------|---------|
| ServiceDown | Critical | 30 seconds | Restart container |
| HighCPUUsage | Warning | 2 minutes | Optimize resources |
| DatabaseIssues | Critical | 30 seconds | Recover database |
| HighErrorRate | Warning | 1 minute | Performance tune |
| MemoryExhaustion | Critical | 30 seconds | Scale or restart |

---

## Testing & Validation

### Automated Test Suite
```bash
# Run comprehensive tests
cd monitoring/
./scripts/test-self-healing.sh
```

### Manual Testing Scenarios

#### Test 1: Service Failure Recovery
```bash
# Simulate backend failure
docker stop qr-backend

# Expected: Service restarts within 60 seconds
# Verify: docker ps | grep qr-backend
```

#### Test 2: High Resource Usage
```bash
# Create CPU stress
docker run -d --name cpu-stress --rm alpine sh -c "while true; do :; done"

# Expected: Resource optimization triggered after 2 minutes
# Cleanup: docker stop cpu-stress
```

#### Test 3: Database Recovery
```bash
# Simulate database issues
docker exec qr-backend pkill -f "python.*app.py"

# Expected: Service restart and database recovery
```

#### Test 4: Manual Alert Testing
```bash
# Trigger test alert
curl -X POST http://localhost:8080/webhook \
  -H "Content-Type: application/json" \
  -d '{
    "alerts": [{
      "labels": {"alertname": "ServiceDown", "service": "qr-scanner-backend"},
      "status": "firing"
    }]
  }'

# Expected: Webhook receiver logs show alert handling
```

### Validation Checklist
- [ ] All 8 containers running (`docker ps`)
- [ ] Prometheus targets showing UP status
- [ ] Alertmanager webhook configuration working
- [ ] Grafana dashboards displaying data
- [ ] Webhook receiver responding to health checks
- [ ] QR Scanner app accessible and functional
- [ ] Automatic recovery working (test service stop)
- [ ] Logs showing proper alert handling

---

## Configuration

### Customizing Alert Thresholds

Edit `monitoring/prometheus/alert_rules.yml`:
```yaml
# Example: Change CPU threshold from 90% to 80%
- alert: HighCPUUsage
  expr: 100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80  # Changed from 90
  for: 2m  # You can also change the duration
```

### Adding New Recovery Actions

1. **Create new Ansible playbook**:
```bash
# Create monitoring/ansible/playbooks/custom-recovery.yml
cat > monitoring/ansible/playbooks/custom-recovery.yml << 'EOF'
---
- name: Custom Recovery Action
  hosts: localhost
  tasks:
    - name: Your custom recovery steps
      shell: echo "Custom recovery action"
EOF
```

2. **Add handler to webhook receiver**:
```python
# In monitoring/alertmanager/webhook-receiver.py
if alertname == 'YourCustomAlert':
    execute_ansible_playbook('custom-recovery.yml')
```

### Modifying Notification Channels

Edit `monitoring/alertmanager/alertmanager.yml`:
```yaml
# Add Slack notifications
receivers:
  - name: 'slack-alerts'
    slack_configs:
      - api_url: 'YOUR_SLACK_WEBHOOK_URL'
        channel: '#alerts'
        title: 'QR Scanner Alert'
        text: '{{ range .Alerts }}{{ .Annotations.summary }}{{ end }}'
```

---

## Troubleshooting

### Common Issues and Solutions

#### Issue 1: Docker Permission Denied
```bash
# Symptoms: Cannot connect to Docker daemon
# Solution:
sudo usermod -aG docker $USER
# Log out and back in
newgrp docker  # Alternative to logging out
```

#### Issue 2: Port Already in Use
```bash
# Check what's using the port
sudo lsof -i :9090

# Kill the process or change port in docker-compose.yml
ports:
  - "9091:9090"  # Change external port
```

#### Issue 3: Services Not Starting
```bash
# Check logs for each service
docker logs prometheus
docker logs alertmanager  
docker logs webhook-receiver

# Common fixes:
docker-compose down
docker-compose up -d --build
```

#### Issue 4: Webhook Not Receiving Alerts
```bash
# Test webhook directly
curl -X POST http://localhost:8080/webhook \
  -H "Content-Type: application/json" \
  -d '{"alerts": [{"labels": {"alertname": "Test"}, "status": "firing"}]}'

# Check webhook logs
docker logs webhook-receiver -f
```

#### Issue 5: Ansible Playbooks Failing
```bash
# Test Ansible connectivity
ansible localhost -m ping

# Run playbook manually for debugging
ansible-playbook monitoring/ansible/playbooks/restart-services.yml \
  -i monitoring/ansible/inventory.yml \
  --extra-vars '{"target_service": "qr-backend"}' -v
```

#### Issue 6: Metrics Not Appearing in Prometheus
```bash
# Check if metrics endpoint is working
curl http://localhost:5000/metrics

# Verify Prometheus targets
# Go to http://localhost:9090/targets
# All targets should show "UP" status
```

### Log Locations
- **Webhook Receiver**: `docker logs webhook-receiver`
- **Prometheus**: `docker logs prometheus`
- **Alertmanager**: `docker logs alertmanager`
- **QR Backend**: `docker logs qr-backend`
- **System Logs**: `/var/log/syslog`

### Health Check Commands
```bash
# Check all containers
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Test service endpoints
curl -s http://localhost:9090/-/healthy  # Prometheus
curl -s http://localhost:9093/-/healthy  # Alertmanager
curl -s http://localhost:8080/health     # Webhook receiver
curl -s http://localhost:5000/health     # QR Backend

# View current alerts
curl -s http://localhost:9090/api/v1/alerts | jq '.'
```

---

## 🧪 Testing & Validation

### Comprehensive Test Procedure

#### 1. Environment Validation
```bash
# Run full environment check
cd monitoring/
./scripts/test-self-healing.sh

# Manual verification
docker ps | grep -E "(prometheus|alertmanager|webhook-receiver|qr-backend|qr-frontend)"
```

#### 2. Service Failure Recovery Test
```bash
# Test backend failure recovery
echo "Testing backend service recovery..."
docker stop qr-backend

# Monitor recovery process
echo "Monitoring recovery (this will take ~60 seconds)..."
timeout 120 bash -c 'while true; do
  if docker ps | grep -q qr-backend; then
    echo " Service recovered automatically!"
    break
  fi
  echo " Waiting for recovery..."
  sleep 5
done'
```

#### 3. Resource Stress Test
```bash
# Create CPU stress
echo "Creating CPU stress test..."
docker run -d --name stress-test --rm \
  --cpus=".5" \
  alpine sh -c "while true; do :; done"

# Monitor for 3 minutes
sleep 180

# Check if optimization was triggered
docker logs webhook-receiver | grep -i "optimize"

# Cleanup
docker stop stress-test
```

#### 4. Alert Pipeline Test
```bash
# Test alert pipeline
curl -X POST http://localhost:8080/webhook \
  -H "Content-Type: application/json" \
  -d '{
    "alerts": [{
      "labels": {
        "alertname": "TestAlert",
        "service": "qr-scanner-backend",
        "severity": "critical"
      },
      "status": "firing",
      "annotations": {
        "summary": "Test alert for validation"
      }
    }]
  }'

# Check logs for handling
docker logs webhook-receiver | tail -10
```

### Expected Test Results
-  Stopped services restart within 60 seconds
-  High resource usage triggers optimization
-  Manual alerts trigger appropriate playbooks
-  All monitoring endpoints respond healthy
-  Grafana shows real-time metrics

---

##  Monitoring Features

### Metrics Dashboard (Grafana)

#### Service Health Panel
- Service uptime percentage
- Response time trends
- Error rate monitoring
- Request volume

#### System Resources Panel
- CPU usage over time
- Memory consumption
- Disk space utilization
- Network I/O

#### QR Scanner Specific Metrics
- QR codes scanned per minute
- QR codes generated per minute
- Scan success/failure rate
- Average processing time

#### Alert Status Panel
- Active alerts count
- Alert history
- Recovery action log
- System health score

### Prometheus Queries Examples
```promql
# Service uptime
up{job="qr-scanner-backend"}

# Request rate
rate(http_requests_total[5m])

# Error rate
rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m])

# Response time 95th percentile
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))
```

---

##  Self-Healing Capabilities

### Recovery Workflows

#### Service Down Recovery
```yaml
Trigger: up == 0 for 30s
Actions:
  1. Stop failed container
  2. Remove container
  3. Start new container
  4. Wait for health check
  5. Verify service responding
  6. Log recovery status
```

#### Performance Degradation Recovery
```yaml
Trigger: High CPU/Memory for 2m
Actions:
  1. Clear system caches
  2. Optimize Docker containers
  3. Clean unused resources
  4. Restart services
  5. Monitor improvement
```

#### Database Recovery
```yaml
Trigger: Database connection errors
Actions:
  1. Check database container status
  2. Restart database if needed
  3. Test connectivity
  4. Recreate schema if corrupted
  5. Restart dependent services
```

### Escalation Procedures
1. **First Attempt**: Simple service restart
2. **Second Attempt**: Resource optimization
3. **Third Attempt**: Full container recreation
4. **Final Attempt**: Complete stack recovery
5. **Manual Intervention**: Alert administrators

---

## Configuration

### Environment Variables
Create `monitoring/.env`:
```bash
# Monitoring Configuration
PROMETHEUS_RETENTION=30d
GRAFANA_ADMIN_PASSWORD=admin123
WEBHOOK_RECEIVER_LOG_LEVEL=INFO

# Alert Configuration  
ALERT_EMAIL=admin@yourcompany.com
SLACK_WEBHOOK_URL=https://hooks.slack.com/your/webhook

# QR Scanner Configuration
QR_BACKEND_URL=http://qr-backend:5000
QR_FRONTEND_URL=http://qr-frontend:3000
```

### Customizing Alert Thresholds
```yaml
# monitoring/prometheus/alert_rules.yml
groups:
  - name: custom_thresholds
    rules:
      - alert: CustomCPUAlert
        expr: cpu_usage > 75  # Lower threshold
        for: 1m              # Faster response
        labels:
          severity: warning
          team: devops
```

### Adding Custom Recovery Scripts
```yaml
# monitoring/ansible/playbooks/custom-action.yml
---
- name: Custom Recovery Action
  hosts: localhost
  tasks:
    - name: Your custom steps
      shell: |
        # Your recovery commands here
        systemctl restart nginx
        docker system prune -f
        
    - name: Verify recovery
      uri:
        url: http://localhost:3000
        status_code: 200
```

---

## Advanced Usage

### Production Deployment Considerations

#### Security Hardening
```bash
# Create dedicated monitoring user
sudo useradd -r -s /bin/false monitoring

# Secure configuration files
chmod 600 monitoring/alertmanager/alertmanager.yml
chown monitoring:monitoring monitoring/alertmanager/alertmanager.yml
```

#### SSL/TLS Configuration
```yaml
# Add to docker-compose.yml for HTTPS
nginx-proxy:
  image: nginx:alpine
  ports:
    - "443:443"
  volumes:
    - ./ssl:/etc/nginx/ssl
  # SSL configuration
```

#### External Database Integration
```yaml
# monitoring/prometheus/prometheus.yml
scrape_configs:
  - job_name: 'external-db'
    static_configs:
      - targets: ['db.yourcompany.com:5432']
```

### Scaling for Production

#### Multi-Node Setup
```yaml
# monitoring/ansible/inventory.yml
production:
  hosts:
    web-server-1:
      ansible_host: 10.0.1.10
    web-server-2:  
      ansible_host: 10.0.1.11
    db-server:
      ansible_host: 10.0.1.20
```

#### Load Balancer Integration
```nginx
# /etc/nginx/conf.d/qr-scanner.conf
upstream qr_backend {
    server qr-backend-1:5000;
    server qr-backend-2:5000;
    server qr-backend-3:5000;
}

server {
    listen 80;
    location / {
        proxy_pass http://qr_backend;
        proxy_set_header Host $host;
    }
}
```

### Custom Metrics Integration

#### Adding Business Metrics
```python
# In your backend/app.py
from prometheus_client import Counter, Histogram

# Custom metrics
QR_SCANS_BY_TYPE = Counter('qr_scans_by_type_total', 'QR scans by type', ['qr_type'])
SCAN_PROCESSING_TIME = Histogram('qr_scan_processing_seconds', 'QR scan processing time')

@app.route('/scan', methods=['POST'])
def scan_qr():
    start_time = time.time()
    
    # Your QR scanning logic
    result = process_qr_scan(request.files['image'])
    
    # Record metrics
    QR_SCANS_BY_TYPE.labels(qr_type=result.type).inc()
    SCAN_PROCESSING_TIME.observe(time.time() - start_time)
    
    return jsonify(result)
```

---

## 📞 Support and Maintenance

### Regular Maintenance Tasks

#### Weekly Tasks
```bash
# Clean up old logs
find /var/log -name "*.log" -mtime +7 -delete

# Update container images
cd monitoring/
docker-compose pull
docker-compose up -d
```

#### Monthly Tasks
```bash
# Review alert thresholds
# Check disk space usage
# Update security patches
sudo apt-get update && sudo apt-get upgrade

# Backup configuration
tar -czf monitoring-backup-$(date +%Y%m%d).tar.gz monitoring/
```

### Performance Tuning

#### High Traffic Optimization
```yaml
# Increase scrape frequency for high-traffic periods
global:
  scrape_interval: 5s  # From 15s
  evaluation_interval: 5s  # From 15s
```

#### Resource Limits
```yaml
# docker-compose.yml
services:
  prometheus:
    deploy:
      resources:
        limits:
          memory: 2G
          cpus: '1.0'
```

### Backup and Recovery

#### Configuration Backup
```bash
#!/bin/bash
# backup-config.sh
DATE=$(date +%Y%m%d_%H%M%S)
tar -czf "monitoring-backup-$DATE.tar.gz" monitoring/
echo "Backup created: monitoring-backup-$DATE.tar.gz"
```

#### Disaster Recovery
```bash
# Restore from backup
tar -xzf monitoring-backup-YYYYMMDD_HHMMSS.tar.gz
cd monitoring/
docker-compose down
docker-compose up -d --build
```

---

## Monitoring Best Practices

### Alert Tuning
- Start with conservative thresholds
- Monitor false positive rates
- Adjust based on application behavior
- Document all threshold changes

### Performance Optimization
- Monitor Prometheus memory usage
- Tune retention policies
- Use recording rules for complex queries
- Regular cleanup of old data

### Security Considerations
- Secure webhook endpoints
- Use authentication for Grafana
- Restrict network access
- Regular security updates

---

## Success Metrics

Your self-healing infrastructure is working correctly when you see:

### Operational Metrics
- **MTTR** (Mean Time To Recovery): < 2 minutes
- **Availability**: > 99.9% uptime
- **False Positive Rate**: < 5% of alerts
- **Recovery Success Rate**: > 95%

### System Health Indicators
- All Prometheus targets showing "UP"
- Alert resolution without manual intervention
- Consistent application performance
- Proactive issue prevention

---

##  Changelog and Updates

### Version 1.0 Features
- Basic service monitoring
-  Automatic restart capabilities
-  Resource optimization
-  Alert management
-  Grafana dashboards

### Planned Enhancements
- Machine learning-based anomaly detection
- Predictive scaling
- Advanced notification channels
- Multi-region deployment support

---

## Ready to deploy? Run `./setup.sh` and follow the quick start guide above!**

# Creator
Name: Mohd Azam Uddin

Role: DevOps Intern

Contribution: Monitored a server's performance using Netdata, gaining valuable experience in system observability and metrics analysis.
