#!/bin/bash

set -e

echo "🚀 Setting up Self-Healing Infrastructure for QR Scanner App"
echo "=============================================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   print_error "This script should not be run as root"
   exit 1
fi

# Create directory structure
print_status "Creating directory structure..."
mkdir -p monitoring/{prometheus,alertmanager,ansible/{playbooks,roles,group_vars},grafana/{dashboards,provisioning/{dashboards,datasources}},scripts}

# Install required packages
print_status "Installing required packages..."
sudo apt-get update -qq
sudo apt-get install -y docker.io docker-compose python3 python3-pip ansible curl jq

# Install Docker Compose if not available
if ! command -v docker-compose &> /dev/null; then
    print_status "Installing Docker Compose..."
    sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
fi

# Install Python packages
print_status "Installing Python packages..."
pip3 install --user flask requests prometheus-client

# Install Ansible collections
print_status "Installing Ansible collections..."
ansible-galaxy collection install community.docker --force

# Add user to docker group
print_status "Configuring Docker permissions..."
sudo usermod -aG docker $USER

# Create webhook receiver Dockerfile
print_status "Creating webhook receiver configuration..."
cat > monitoring/alertmanager/Dockerfile << 'EOF'
FROM python:3.9-slim

WORKDIR /app

RUN apt-get update && apt-get install -y \
    ansible \
    docker.io \
    curl \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir flask requests ansible docker

COPY webhook-receiver.py .
COPY requirements.txt .

EXPOSE 8080

CMD ["python", "webhook-receiver.py"]
EOF

# Create requirements.txt
cat > monitoring/alertmanager/requirements.txt << 'EOF'
flask==2.3.3
requests==2.31.0
ansible==8.5.0
docker==6.1.3
prometheus-client==0.17.1
EOF

# Create Grafana datasource configuration
print_status "Configuring Grafana..."
mkdir -p monitoring/grafana/provisioning/{datasources,dashboards}

cat > monitoring/grafana/provisioning/datasources/prometheus.yml << 'EOF'
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
EOF

cat > monitoring/grafana/provisioning/dashboards/dashboard.yml << 'EOF'
apiVersion: 1

providers:
  - name: 'QR Scanner Dashboards'
    orgId: 1
    folder: 'QR Scanner'
    type: file
    disableDeletion: false
    updateIntervalSeconds: 10
    allowUiUpdates: true
    options:
      path: /etc/grafana/provisioning/dashboards
EOF

# Create environment file
print_status "Creating environment configuration..."
cat > monitoring/.env << 'EOF'
# Monitoring Configuration
PROMETHEUS_RETENTION=30d
GRAFANA_ADMIN_PASSWORD=admin123
WEBHOOK_RECEIVER_LOG_LEVEL=INFO

# QR Scanner App Configuration
QR_BACKEND_URL=http://qr-backend:5000
QR_FRONTEND_URL=http://qr-frontend:3000

# Alert Configuration
SMTP_HOST=localhost
SMTP_PORT=587
ALERT_EMAIL=alerts@qrscanner.local
EOF

# Make scripts executable
chmod +x monitoring/scripts/*.sh 2>/dev/null || true

# Create startup script
cat > monitoring/start.sh << 'EOF'
#!/bin/bash

echo "🚀 Starting Self-Healing Infrastructure..."

# Start monitoring stack
docker-compose up -d

# Wait for services to be ready
echo "⏳ Waiting for services to be ready..."
sleep 30

# Check service health
services=("prometheus:9090" "alertmanager:9093" "grafana:3001" "webhook-receiver:8080")
for service in "${services[@]}"; do
    host=$(echo $service | cut -d: -f1)
    port=$(echo $service | cut -d: -f2)
    
    if curl -s http://localhost:$port > /dev/null; then
        echo "✅ $host is running"
    else
        echo "❌ $host failed to start"
    fi
done

echo ""
echo "🎉 Self-Healing Infrastructure is ready!"
echo ""
echo "📊 Access URLs:"
echo "   Prometheus:  http://localhost:9090"
echo "   Alertmanager: http://localhost:9093"
echo "   Grafana:     http://localhost:3001 (admin/admin123)"
echo ""
echo "🔧 To test the self-healing system:"
echo "   ./scripts/test-self-healing.sh"
EOF

chmod +x monitoring/start.sh

# Create comprehensive README
cat > monitoring/README.md << 'EOF'
# Self-Healing Infrastructure for QR Scanner App

This monitoring and self-healing system provides automated failure detection and recovery for your QR Scanner application.

## Features

- 🔍 **Comprehensive Monitoring**: Prometheus-based metrics collection
- 🚨 **Intelligent Alerting**: Multi-level alerting with Alertmanager
- 🔧 **Automated Recovery**: Ansible-based self-healing procedures
- 📊 **Visual Dashboards**: Grafana dashboards for real-time insights
- 🧪 **Testing Tools**: Scripts to simulate failures and test recovery

## Quick Start

1. **Start the infrastructure:**
   ```bash
   ./start.sh
   ```

2. **Test self-healing capabilities:**
   ```bash
   ./scripts/test-self-healing.sh
   ```

3. **Access monitoring interfaces:**
   - Prometheus: http://localhost:9090
   - Alertmanager: http://localhost:9093  
   - Grafana: http://localhost:3001

## Alert Types

### Critical Alerts (Auto-Recovery)
- Service Down → Automatic restart
- Database Connection Failed → Database recovery procedure
- Container Memory Exhaustion → Resource reallocation

### Warning Alerts (Proactive Actions)
- High CPU/Memory Usage → Service scaling
- Slow Response Times → Performance optimization
- High Error Rates → Health checks and optimization

## Self-Healing Actions

1. **Service Restart**: Automatically restart failed containers
2. **Resource Scaling**: Scale services during high load
3. **Database Recovery**: Restore database connections and integrity
4. **Performance Optimization**: Clear caches and optimize resources
5. **Full Recovery**: Complete system restoration for critical failures

## Customization

- **Alert thresholds**: Edit `prometheus/alert_rules.yml`
- **Recovery actions**: Modify Ansible playbooks in `ansible/playbooks/`
- **Notification channels**: Update `alertmanager/alertmanager.yml`

## Logs and Troubleshooting

- Webhook receiver logs: `/var/log/webhook-receiver.log`
- Ansible execution logs: Check individual playbook outputs
- Service logs: `docker-compose logs [service-name]`

## Architecture

```
[QR Scanner App] → [Prometheus] → [Alertmanager] → [Webhook Receiver] → [Ansible] → [Recovery Actions]
                                      ↓
                                  [Grafana Dashboard]
```
EOF

print_status "✅ Self-healing infrastructure setup completed!"
print_warning "⚠️  Please log out and log back in for Docker group changes to take effect"

echo ""
echo -e "${BLUE}📋 Next Steps:${NC}"
echo "1. Restart your terminal session (for Docker group membership)"
echo "2. Start your QR Scanner application"
echo "3. Run: cd monitoring && ./start.sh"
echo "4. Test the system: ./scripts/test-self-healing.sh"
echo ""
echo -e "${GREEN}🎯 The system will automatically:${NC}"
echo "   • Monitor your QR Scanner services"
echo "   • Detect failures and performance issues"  
echo "   • Execute automated recovery procedures"
echo "   • Scale services under load"
echo "   • Log all activities for review"
echo ""
echo -e "${YELLOW}📖 Documentation: monitoring/README.md${NC}"

#!/bin/bash

set -e

echo "🚀 Setting up Self-Healing Infrastructure for QR Scanner App"

# Create directory structure
echo "📁 Creating directory structure..."
mkdir -p monitoring/{prometheus,alertmanager,ansible/{playbooks,roles},grafana,scripts}
mkdir -p monitoring/ansible/playbooks

# Install required packages
echo "📦 Installing required packages..."
sudo apt-get update
sudo apt-get install -y docker.io docker-compose python3 python3-pip ansible

# Install Python packages for webhook receiver
pip3 install flask requests

# Install Ansible collections
echo "🔧 Installing Ansible collections..."
ansible-galaxy collection install community.docker

# Set up Docker permissions
sudo usermod -aG docker $USER

# Create Dockerfile for webhook receiver
cat > monitoring/alertmanager/Dockerfile << 'EOF'
FROM python:3.9-slim

WORKDIR /app

RUN apt-get update && apt-get install -y \
    ansible \
    docker.io \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY webhook-receiver.py .

CMD ["python", "webhook-receiver.py"]
EOF

# Create requirements.txt for webhook receiver
cat > monitoring/alertmanager/requirements.txt << 'EOF'
flask==2.3.3
requests==2.31.0
ansible==8.5.0
docker==6.1.3
EOF

# Make scripts executable
chmod +x setup.sh

echo "✅ Basic setup complete!"
echo ""
echo "Next steps:"
echo "1. Start your QR Scanner application with docker-compose"
echo "2. Run: cd monitoring && docker-compose up -d"
echo "3. Access Prometheus at http://localhost:9090"
echo "4. Access Alertmanager at http://localhost:9093"
echo "5. Access Grafana at http://localhost:3001 (admin/admin123)"
echo ""
echo "🔍 The system will automatically:"
echo "   - Monitor your QR Scanner services"
echo "   - Detect failures and performance issues"
echo "   - Execute automated recovery procedures"
echo "   - Log all activities for review"