from flask import render_template, request, jsonify
from app.main import bp
from app import db
import os
import psutil
from datetime import datetime


@bp.route('/')
@bp.route('/index')
def index():
    """Home page route."""
    return render_template('index.html', title='Home')


@bp.route('/health')
def health_check():
    """Health check endpoint for monitoring."""
    try:
        # Basic database connectivity check
        db.session.execute('SELECT 1')
        db_status = 'healthy'
    except Exception as e:
        db_status = f'unhealthy: {str(e)}'

    return jsonify({
        'status': 'healthy' if db_status == 'healthy' else 'degraded',
        'message': 'Application is running',
        'timestamp': datetime.utcnow().isoformat(),
        'database': db_status,
        'version': '1.0.0'
    })


@bp.route('/health/live')
def liveness_check():
    """Kubernetes liveness probe endpoint."""
    return jsonify({
        'status': 'alive',
        'timestamp': datetime.utcnow().isoformat()
    })


@bp.route('/health/ready')
def readiness_check():
    """Kubernetes readiness probe endpoint."""
    try:
        # Check database connection
        db.session.execute('SELECT 1')

        # Check if application is ready to serve traffic
        return jsonify({
            'status': 'ready',
            'timestamp': datetime.utcnow().isoformat(),
            'checks': {
                'database': 'healthy'
            }
        })
    except Exception as e:
        return jsonify({
            'status': 'not_ready',
            'timestamp': datetime.utcnow().isoformat(),
            'checks': {
                'database': f'unhealthy: {str(e)}'
            }
        }), 503


@bp.route('/health/metrics')
def health_metrics():
    """Basic application metrics for monitoring."""
    try:
        # Get system metrics
        cpu_percent = psutil.cpu_percent()
        memory = psutil.virtual_memory()
        disk = psutil.disk_usage('/')

        return jsonify({
            'status': 'healthy',
            'timestamp': datetime.utcnow().isoformat(),
            'metrics': {
                'cpu_percent': cpu_percent,
                'memory_percent': memory.percent,
                'memory_used_gb': round(memory.used / (1024**3), 2),
                'memory_total_gb': round(memory.total / (1024**3), 2),
                'disk_percent': round((disk.used / disk.total) * 100, 2),
                'disk_free_gb': round(disk.free / (1024**3), 2)
            },
            'environment': {
                'flask_env': os.environ.get('FLASK_ENV', 'unknown'),
                'python_version': os.sys.version.split()[0]
            }
        })
    except Exception as e:
        return jsonify({
            'status': 'error',
            'message': f'Failed to collect metrics: {str(e)}',
            'timestamp': datetime.utcnow().isoformat()
        }), 500