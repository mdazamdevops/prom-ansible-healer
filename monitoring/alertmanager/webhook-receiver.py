from flask import Flask, request, jsonify
import subprocess
import logging
import json
from datetime import datetime
import os

app = Flask(__name__)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('/var/log/webhook-receiver.log'),
        logging.StreamHandler()
    ]
)

def execute_ansible_playbook(playbook, extra_vars=None):
    """Execute Ansible playbook"""
    cmd = [
        'ansible-playbook',
        f'/ansible/playbooks/{playbook}',
        '-i', '/ansible/inventory.yml',
        '--connection=local'
    ]
    
    if extra_vars:
        cmd.extend(['--extra-vars', json.dumps(extra_vars)])
    
    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
        logging.info(f"Executed {playbook}: return code {result.returncode}")
        if result.stdout:
            logging.info(f"Output: {result.stdout}")
        if result.stderr:
            logging.error(f"Error: {result.stderr}")
        return result.returncode == 0
    except Exception as e:
        logging.error(f"Error executing {playbook}: {str(e)}")
        return False

@app.route('/webhook', methods=['POST'])
def handle_webhook():
    """Handle webhook alerts"""
    data = request.json
    logging.info(f"Received webhook: {data}")
    
    for alert in data.get('alerts', []):
        alertname = alert['labels'].get('alertname')
        service = alert['labels'].get('service', 'unknown')
        status = alert.get('status')
        
        if status == 'firing':
            if alertname == 'ServiceDown':
                logging.info(f"Restarting service: {service}")
                execute_ansible_playbook('restart-services.yml', {'target_service': service})
            elif alertname in ['HighCPUUsage', 'HighMemoryUsage']:
                logging.info("Optimizing resources")
                execute_ansible_playbook('optimize-resources.yml')
    
    return jsonify({'status': 'received'}), 200

@app.route('/webhook/critical', methods=['POST'])
def handle_critical_webhook():
    """Handle critical alerts"""
    data = request.json
    
    for alert in data.get('alerts', []):
        alertname = alert['labels'].get('alertname')
        service = alert['labels'].get('service', 'unknown')
        
        logging.critical(f"CRITICAL: {alertname} for {service}")
        
        if alertname == 'ServiceDown':
            success = execute_ansible_playbook('restart-services.yml', {'target_service': service})
            if not success:
                execute_ansible_playbook('full-recovery.yml')
    
    return jsonify({'status': 'handled'}), 200

@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({'status': 'healthy', 'timestamp': datetime.utcnow().isoformat()}), 200

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080, debug=False)
