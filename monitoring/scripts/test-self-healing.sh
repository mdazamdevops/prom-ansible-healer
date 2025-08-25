#!/bin/bash

echo "🧪 Testing Self-Healing System"
echo "=============================="

# Test 1: Service failure simulation
echo ""
echo "Test 1: Simulating backend service failure..."
if docker ps --format "{{.Names}}" | grep -q "qr-backend"; then
    echo "Stopping qr-backend container..."
    docker stop qr-backend
    
    echo "Waiting 60 seconds for auto-recovery..."
    sleep 60
    
    if docker ps --format "{{.Names}}" | grep -q "qr-backend"; then
        echo "✅ PASS: Service automatically recovered"
    else
        echo "❌ FAIL: Service was not recovered"
        echo "💡 Manual recovery: docker start qr-backend"
    fi
else
    echo "⚠️  qr-backend container not found - skipping test"
fi

# Test 2: Check monitoring endpoints
echo ""
echo "Test 2: Monitoring stack health check..."
endpoints=("prometheus:9090" "alertmanager:9093" "webhook-receiver:8080" "grafana:3001")

for endpoint in "${endpoints[@]}"; do
    name=$(echo $endpoint | cut -d: -f1)
    port=$(echo $endpoint | cut -d: -f2)
    
    if curl -s "http://localhost:$port" > /dev/null 2>&1; then
        echo "✅ $name is responding"
    else
        echo "❌ $name is not responding"
    fi
done

# Test 3: Manual webhook test
echo ""
echo "Test 3: Manual webhook trigger..."
curl -X POST http://localhost:8080/webhook \
  -H "Content-Type: application/json" \
  -d '{
    "alerts": [{
      "labels": {
        "alertname": "TestAlert",
        "service": "test-service"
      },
      "status": "firing"
    }]
  }' 2>/dev/null

if [ $? -eq 0 ]; then
    echo "✅ Webhook test successful"
else
    echo "❌ Webhook test failed"
fi

echo ""
echo "🎉 Testing completed!"
echo "📋 Check logs: docker logs webhook-receiver"
