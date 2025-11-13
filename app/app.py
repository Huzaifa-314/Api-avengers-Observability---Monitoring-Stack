#!/usr/bin/env python3
"""
Demo web application with /metrics endpoint for Prometheus monitoring.
Exposes mock metrics for CPU, memory, response time, and health status.
"""

from flask import Flask, jsonify, request
import time
import random
import os
from prometheus_client import Counter, Histogram, Gauge, generate_latest, CONTENT_TYPE_LATEST

app = Flask(__name__)

# Prometheus metrics
http_requests_total = Counter(
    'demo_app_http_requests_total',
    'Total HTTP requests',
    ['method', 'endpoint', 'status']
)

http_request_duration_seconds = Histogram(
    'demo_app_http_request_duration_seconds',
    'HTTP request duration in seconds',
    ['method', 'endpoint']
)

health_status = Gauge(
    'demo_app_health_status',
    'Application health status (1 = healthy, 0 = unhealthy)',
)

cpu_usage = Gauge(
    'demo_app_cpu_usage_percent',
    'Simulated CPU usage percentage',
)

memory_usage = Gauge(
    'demo_app_memory_usage_bytes',
    'Simulated memory usage in bytes',
)

# Initialize health status as healthy
health_status.set(1)

@app.route('/')
def index():
    """Root endpoint"""
    return jsonify({
        'message': 'Demo Application for Observability',
        'status': 'running',
        'endpoints': {
            '/health': 'Health check endpoint',
            '/metrics': 'Prometheus metrics endpoint',
            '/simulate-load': 'Simulate CPU load (for testing alerts)'
        }
    })

@app.route('/health')
def health():
    """Health check endpoint"""
    # Randomly simulate unhealthy state (5% chance)
    if random.random() < 0.05:
        health_status.set(0)
        return jsonify({'status': 'unhealthy'}), 503
    else:
        health_status.set(1)
        return jsonify({'status': 'healthy'}), 200

@app.route('/metrics')
def metrics():
    """Prometheus metrics endpoint"""
    # Simulate CPU usage (random between 20-90%)
    cpu_usage.set(random.uniform(20, 90))
    
    # Simulate memory usage (random between 100MB - 500MB)
    memory_usage.set(random.uniform(100 * 1024 * 1024, 500 * 1024 * 1024))
    
    return generate_latest(), 200, {'Content-Type': CONTENT_TYPE_LATEST}

@app.route('/simulate-load')
def simulate_load():
    """Simulate high CPU load for testing alerts"""
    # Simulate high CPU (75-95%)
    cpu_usage.set(random.uniform(75, 95))
    
    # Simulate slow response
    time.sleep(random.uniform(0.5, 2.0))
    
    return jsonify({
        'message': 'Simulated high load',
        'cpu_usage': cpu_usage._value.get()
    })

@app.before_request
def before_request():
    """Track request metrics"""
    request.start_time = time.time()

@app.after_request
def after_request(response):
    """Record request metrics after response"""
    duration = time.time() - request.start_time
    
    http_requests_total.labels(
        method=request.method,
        endpoint=request.endpoint or 'unknown',
        status=response.status_code
    ).inc()
    
    http_request_duration_seconds.labels(
        method=request.method,
        endpoint=request.endpoint or 'unknown'
    ).observe(duration)
    
    return response

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8000, debug=False)

