#!/bin/bash

echo "🚀 Starting Self-Healing Infrastructure..."

# Build and start monitoring stack
docker-compose up -d --build

# Wait for services to be ready
echo "⏳ Waiting for services to start..."
sleep 30

# Check service health
services=("prometheus:9090/-/healthy" "alertmanager:9093/-/healthy" "webhook-receiver:8080/health" "grafana:3001/api/health")

for service in "${services[@]}"; do
    name=$(echo $service | cut -d: -f1)
    endpoint="http://localhost:${service#*:}"
    
    if curl -s "$endpoint" > /dev/null 2>&1; then
        echo "✅ $name is running"
    else
        echo "❌ $name is not responding"
    fi
done

echo ""
echo "🎉 Monitoring infrastructure is ready!"
echo ""
echo "📊 Access URLs:"
echo "   Prometheus:   http://localhost:9090"
echo "   Alertmanager: http://localhost:9093" 
echo "   Grafana:      http://localhost:3001 (admin/admin123)"
echo "   Webhook:      http://localhost:8080/health"
echo ""
echo "🔧 To test self-healing:"
echo "   docker stop qr-backend  # Simulate failure"
echo "   # Wait 60 seconds for auto-recovery"
