from flask import jsonify, request
from app.api import bp


@bp.route('/ping')
def ping():
    """Simple ping endpoint for API testing."""
    return jsonify({'message': 'pong'})


@bp.route('/status')
def status():
    """API status endpoint."""
    return jsonify({
        'api_version': '1.0',
        'status': 'operational',
        'endpoints': [
            '/api/ping',
            '/api/status'
        ]
    })