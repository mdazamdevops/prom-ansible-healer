"""
Add Prometheus metrics endpoints to QR Scanner application
This script modifies the existing Flask backend to expose metrics
"""

import os
import sys

# Metrics middleware for Flask backend
FLASK_METRICS_CODE = '''
from prometheus_client import Counter, Histogram, Gauge, generate_latest
from prometheus_client.core import CollectorRegistry
from flask import Response
import time

# Prometheus metrics
REQUEST_COUNT = Counter('http_requests_total', 'Total HTTP requests', ['method', 'endpoint', 'status'])
REQUEST_DURATION = Histogram('http_request_duration_seconds', 'HTTP request duration', ['method', 'endpoint'])
ACTIVE_CONNECTIONS = Gauge('active_connections', 'Active connections to the service')
QR_SCANS_TOTAL = Counter('qr_scans_total', 'Total QR codes scanned', ['status'])
QR_GENERATIONS_TOTAL = Counter('qr_generations_total', 'Total QR codes generated')
DATABASE_CONNECTIONS = Gauge('database_connections_active', 'Active database connections')

def setup_metrics(app):
    @app.before_request
    def before_request():
        request.start_time = time.time()
        ACTIVE_CONNECTIONS.inc()

    @app.after_request
    def after_request(response):
        request_duration = time.time() - request.start_time
        REQUEST_DURATION.labels(
            method=request.method,
            endpoint=request.endpoint or 'unknown'
        ).observe(request_duration)
        
        REQUEST_COUNT.labels(
            method=request.method,
            endpoint=request.endpoint or 'unknown',
            status=response.status_code
        ).inc()
        
        ACTIVE_CONNECTIONS.dec()
        return response

    @app.route('/metrics')
    def metrics():
        return Response(generate_latest(), mimetype='text/plain')
    
    @app.route('/health')
    def health():
        return {'status': 'healthy', 'timestamp': time.time()}

# Add these imports to your main app.py:
# from prometheus_client import Counter, Histogram, Gauge, generate_latest
# And call setup_metrics(app) after creating your Flask app
'''

def add_metrics_to_backend():
    """Add metrics endpoint to Flask backend"""
    backend_path = 'backend/app.py'
    
    if os.path.exists(backend_path):
        with open(backend_path, 'r') as f:
            content = f.read()
        
        # Add imports
        if 'prometheus_client' not in content:
            import_line = 'from flask import Flask, request, jsonify\n'
            metrics_import = '''from prometheus_client import Counter, Histogram, Gauge, generate_latest
from prometheus_client.core import CollectorRegistry
import time
'''
            content = content.replace(import_line, import_line + metrics_import)
        
        # Add metrics setup (this would need to be customized based on actual app.py structure)
        print("✅ Metrics template added. Please manually integrate with your Flask app.")
        
        # Write metrics code to separate file for manual integration
        with open('backend/metrics.py', 'w') as f:
            f.write(FLASK_METRICS_CODE)
    
    else:
        print("❌ Backend app.py not found. Please ensure you're running from the project root.")

if __name__ == '__main__':
    add_metrics_to_backend()