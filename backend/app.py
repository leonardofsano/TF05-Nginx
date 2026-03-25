from flask import Flask, jsonify, request
from datetime import datetime
import os
import socket
from functools import wraps
import time

app = Flask(__name__)

# Configuração da instância
INSTANCE_ID = os.getenv('INSTANCE_ID', '1')
INSTANCE_PORT = os.getenv('PORT', '5001')

# Simular diferentes cargas de trabalho
INSTANCE_LOAD = {
    '1': 0.5,   # Carga média
    '2': 0.3,   # Carga leve
    '3': 0.7    # Carga pesada
}

request_count = 0


# Middleware para logging
@app.before_request
def log_request():
    global request_count
    request_count += 1
    print(f"[Instance {INSTANCE_ID}] Request #{request_count}: {request.method} {request.path}")


# Health check endpoint
@app.route('/api/health', methods=['GET'])
def health_check():
    return jsonify({
        'status': 'healthy',
        'instance_id': INSTANCE_ID,
        'port': INSTANCE_PORT,
        'timestamp': datetime.now().isoformat()
    })


# Info endpoint - mostra qual instância processou
@app.route('/api/info', methods=['GET'])
def info():
    """Retorna informações da instância que processou a requisição"""
    # Simular latência baseada na carga
    load = INSTANCE_LOAD.get(INSTANCE_ID, 0.5)
    time.sleep(load * 0.1)  # Simular processamento (0-0.1s)
    
    return jsonify({
        'instance_id': int(INSTANCE_ID),
        'hostname': socket.gethostname(),
        'port': int(INSTANCE_PORT),
        'timestamp': datetime.now().isoformat(),
        'request_count': request_count,
        'load_simulation': f"{load*100}%"
    })


# Produtos endpoint
@app.route('/api/produtos', methods=['GET'])
def get_produtos():
    """Retorna lista de produtos"""
    produtos = [
        {
            'id': '1',
            'name': 'Notebook Dell',
            'description': 'Notebook de alta performance',
            'price': 3500.00,
            'icon': '💻'
        },
        {
            'id': '2',
            'name': 'Teclado Mecânico',
            'description': 'Teclado RGB mecânico',
            'price': 450.00,
            'icon': '⌨️'
        },
        {
            'id': '3',
            'name': 'Mouse Gamer',
            'description': 'Mouse com 16.000 DPI',
            'price': 250.00,
            'icon': '🖱️'
        },
        {
            'id': '4',
            'name': 'Monitor 4K',
            'description': 'Monitor 32" 4K 60Hz',
            'price': 1800.00,
            'icon': '🖥️'
        },
        {
            'id': '5',
            'name': 'WebCam HD',
            'description': 'Webcam 1080p com microfone',
            'price': 350.00,
            'icon': '📹'
        },
        {
            'id': '6',
            'name': 'Headset Gamer',
            'description': 'Headset 7.1 com som surround',
            'price': 600.00,
            'icon': '🎧'
        }
    ]
    
    return jsonify({
        'instance_id': int(INSTANCE_ID),
        'produtos': produtos,
        'total': len(produtos)
    })


# Endpoint para simular processamento longo
@app.route('/api/process', methods=['POST'])
def process_data():
    """Simula processamento de dados"""
    data = request.get_json()
    
    # Simular tempo de processamento
    processing_time = INSTANCE_LOAD.get(INSTANCE_ID, 0.5)
    time.sleep(processing_time)
    
    return jsonify({
        'status': 'success',
        'instance_id': int(INSTANCE_ID),
        'processing_time': f'{processing_time}s',
        'data_received': data,
        'timestamp': datetime.now().isoformat()
    })


# Status das instâncias
@app.route('/api/status', methods=['GET'])
def get_status():
    """Retorna status detalhado"""
    return jsonify({
        'instance_id': int(INSTANCE_ID),
        'status': 'running',
        'uptime': 'running',
        'requests_processed': request_count,
        'timestamp': datetime.now().isoformat(),
        'environment': {
            'hostname': socket.gethostname(),
            'port': INSTANCE_PORT,
            'instance_load': f"{INSTANCE_LOAD.get(INSTANCE_ID, 0.5)*100}%"
        }
    })


# Teste de características do Nginx
@app.route('/api/test-headers', methods=['GET'])
def test_headers():
    """Retorna headers recebidos - útil para debugar load balancer"""
    headers = {}
    for header in request.headers:
        headers[header[0]] = header[1]
    
    return jsonify({
        'instance_id': int(INSTANCE_ID),
        'forwarded_headers': {
            'X-Forwarded-For': request.headers.get('X-Forwarded-For', 'N/A'),
            'X-Forwarded-Proto': request.headers.get('X-Forwarded-Proto', 'N/A'),
            'X-Forwarded-Host': request.headers.get('X-Forwarded-Host', 'N/A'),
            'X-Real-IP': request.headers.get('X-Real-IP', 'N/A'),
            'X-Request-ID': request.headers.get('X-Request-ID', 'N/A')
        },
        'remote_addr': request.remote_addr,
        'host': request.host,
        'timestamp': datetime.now().isoformat()
    })


# 404 Handler
@app.errorhandler(404)
def not_found(error):
    return jsonify({
        'error': 'Endpoint not found',
        'instance_id': int(INSTANCE_ID),
        'path': request.path
    }), 404


# 500 Handler
@app.errorhandler(500)
def internal_error(error):
    return jsonify({
        'error': 'Internal server error',
        'instance_id': int(INSTANCE_ID),
        'message': str(error)
    }), 500


if __name__ == '__main__':
    print(f"[Instance {INSTANCE_ID}] Starting backend API server on port {INSTANCE_PORT}")
    print(f"[Instance {INSTANCE_ID}] Simulated load: {INSTANCE_LOAD.get(INSTANCE_ID, 0.5)*100}%")
    app.run(host='0.0.0.0', port=int(INSTANCE_PORT), debug=False)
