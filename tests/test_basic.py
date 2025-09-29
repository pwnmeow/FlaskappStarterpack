def test_app_creation(app):
    """Test that the app is created successfully."""
    assert app is not None
    assert app.config['TESTING'] is True


def test_index_route(client):
    """Test the index route."""
    response = client.get('/')
    assert response.status_code == 200


def test_health_check(client):
    """Test the health check endpoint."""
    response = client.get('/health')
    assert response.status_code == 200
    json_data = response.get_json()
    assert json_data['status'] == 'healthy'


def test_api_ping(client):
    """Test the API ping endpoint."""
    response = client.get('/api/ping')
    assert response.status_code == 200
    json_data = response.get_json()
    assert json_data['message'] == 'pong'


def test_404_error(client):
    """Test 404 error handling."""
    response = client.get('/nonexistent-page')
    assert response.status_code == 404


def test_api_404_error(client):
    """Test API 404 error handling."""
    response = client.get('/api/nonexistent-endpoint')
    assert response.status_code == 404
    json_data = response.get_json()
    assert json_data['error'] == 'Not found'