from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST
from flask import Response
import time

# Prometheus metrics
REQUEST_COUNT = Counter('http_requests_total', 'Total HTTP requests', ['method', 'endpoint', 'status'])
REQUEST_DURATION = Histogram('http_request_duration_seconds', 'HTTP request duration')
QR_SCANS_TOTAL = Counter('qr_scans_total', 'Total QR codes scanned', ['status'])
QR_GENERATIONS_TOTAL = Counter('qr_generations_total', 'Total QR codes generated')

def setup_metrics(app):
    @app.before_request
    def before_request():
        from flask import request
        request.start_time = time.time()

    @app.after_request
    def after_request(response):
        from flask import request
        request_duration = time.time() - request.start_time
        REQUEST_DURATION.observe(request_duration)
        REQUEST_COUNT.labels(
            method=request.method,
            endpoint=request.endpoint or 'unknown',
            status=response.status_code
        ).inc()
        return response

    @app.route('/metrics')
    def metrics():
        return Response(generate_latest(), mimetype=CONTENT_TYPE_LATEST)
    
    @app.route('/health')
    def health():
        return {'status': 'healthy', 'timestamp': time.time()}

# Usage: Add this to your backend/app.py:
# from metrics import setup_metrics
# setup_metrics(app)
