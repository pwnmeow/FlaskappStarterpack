# Flask App Deployment Guide

## Overview

This Flask application is containerized and ready for deployment using Docker and Kubernetes. The setup follows best practices for production deployments with proper security, scalability, and maintainability.

## Architecture & Coding Standards

### Core Principles

Our codebase follows these fundamental principles to ensure maintainability, scalability, and ease of navigation:

1. **Modular Architecture**: Each major functionality has its own module and files
2. **Separation of Concerns**: Clear boundaries between different aspects of the application
3. **Single Responsibility**: Each function/class has one clear purpose
4. **Explicit is Better**: Functions and variables have descriptive names that indicate their purpose
5. **Configuration Management**: Environment-specific settings are externalized
6. **Security by Design**: Security considerations are built into the architecture

### Project Structure Philosophy

```
app/
├── __init__.py          # Application factory - central app creation
├── models.py            # Database models - all data structures
├── main/               # Main functionality blueprint
│   ├── __init__.py     # Blueprint registration
│   ├── routes.py       # Core application routes and health checks
│   └── errors.py       # Centralized error handling
├── auth/               # Authentication module
│   ├── __init__.py     # Auth blueprint registration
│   └── routes.py       # Login, logout, registration logic
├── api/                # API endpoints module
│   ├── __init__.py     # API blueprint registration
│   └── routes.py       # RESTful API endpoints
├── static/             # Frontend assets (CSS, JS, images)
└── templates/          # Jinja2 templates organized by feature
    ├── base.html       # Base template with common layout
    ├── auth/           # Authentication-related templates
    └── errors/         # Error page templates
```

### Coding Standards

#### Function Documentation

- **Every function must have a docstring** explaining its purpose
- **Use descriptive function names** that indicate what the function does
- **Add inline comments for complex logic** or business rules

```python
# ✅ Good Example
def check_user_authentication_status():
    """Check if the current user is authenticated and active.

    Returns:
        bool: True if user is authenticated and active, False otherwise
    """
    return current_user.is_authenticated and current_user.is_active

# ❌ Bad Example
def check():
    return current_user.is_authenticated and current_user.is_active
```

#### Variable Naming

- Use **descriptive variable names** that explain the data they contain
- Avoid abbreviations unless they're widely understood
- Use **snake_case** for variables and functions, **PascalCase** for classes

```python
# ✅ Good
database_connection_url = os.environ.get('DATABASE_URL')
user_registration_form = RegistrationForm()

# ❌ Bad
db_url = os.environ.get('DATABASE_URL')
form = RegistrationForm()
```

#### Module Organization Rules

1. **Each Blueprint = One Major Feature Area**

   - `main/`: Core application functionality, health checks, home page
   - `auth/`: User authentication, registration, session management
   - `api/`: RESTful endpoints for external consumption

2. **File Responsibilities**

   - `routes.py`: HTTP request handling and response logic
   - `models.py`: Database schemas and data validation
   - `errors.py`: Error handling and custom error pages
   - `__init__.py`: Module initialization and blueprint registration

3. **Template Organization**
   - Group templates by feature area in subdirectories
   - Use inheritance with `base.html` for consistent layout
   - Keep template names descriptive of their purpose

### Configuration Management Standards

#### Environment-Based Configuration

```python
# config/config.py structure
class Config:
    """Base configuration with common settings"""

class DevelopmentConfig(Config):
    """Development-specific settings"""

class ProductionConfig(Config):
    """Production-optimized settings"""
```

#### Environment Variables

- **All secrets must be in environment variables**, never hardcoded
- **Provide sensible defaults** for development
- **Document all required environment variables** in `.env.example`

### Database Standards

#### Model Design

```python
class User(UserMixin, db.Model):
    """User model for authentication and user management."""

    # Clear field names that indicate their purpose
    id = db.Column(db.Integer, primary_key=True)
    username = db.Column(db.String(64), index=True, unique=True, nullable=False)
    email = db.Column(db.String(120), index=True, unique=True, nullable=False)
    password_hash = db.Column(db.String(128))  # Never store plain passwords
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    is_active = db.Column(db.Boolean, default=True)

    def set_password(self, password):
        """Set password hash - method name clearly indicates purpose."""
        self.password_hash = generate_password_hash(password)
```

### Health Check & Monitoring Standards

#### Comprehensive Health Endpoints

- `/health`: Basic application health with database connectivity
- `/health/live`: Kubernetes liveness probe (is the app running?)
- `/health/ready`: Kubernetes readiness probe (can the app serve traffic?)
- `/health/metrics`: System metrics for monitoring dashboards

#### Health Check Implementation Pattern

```python
@bp.route('/health/ready')
def readiness_check():
    """Kubernetes readiness probe endpoint."""
    try:
        # Always test critical dependencies
        db.session.execute('SELECT 1')

        return jsonify({
            'status': 'ready',
            'timestamp': datetime.utcnow().isoformat(),
            'checks': {'database': 'healthy'}
        })
    except Exception as e:
        # Always return proper HTTP status codes
        return jsonify({
            'status': 'not_ready',
            'checks': {'database': f'unhealthy: {str(e)}'}
        }), 503
```

### Security Standards

#### Application Security

- **Non-root container execution**: All containers run as unprivileged users
- **Input validation**: All user inputs are validated and sanitized
- **CSRF protection**: Forms use CSRF tokens
- **Security headers**: Nginx adds security headers to all responses
- **Rate limiting**: Authentication endpoints have rate limiting

#### Secret Management

- **Environment variables**: Secrets are passed via environment variables
- **Kubernetes secrets**: Production secrets stored in Kubernetes Secret objects
- **No hardcoded secrets**: Never commit secrets to version control

### Testing Standards

#### Test Organization

```python
# tests/conftest.py - Shared test fixtures
@pytest.fixture
def app():
    """Create and configure a test app."""
    app = create_app(TestingConfig)
    # Setup code here

# tests/test_basic.py - Descriptive test function names
def test_health_endpoint_returns_healthy_status(client):
    """Test that health endpoint returns healthy status with database check."""
    response = client.get('/health')
    assert response.status_code == 200
    json_data = response.get_json()
    assert json_data['status'] == 'healthy'
```

#### Test Coverage Requirements

- **All routes must have tests**: Ensure endpoints work as expected
- **Database operations**: Test model creation, updates, and queries
- **Error conditions**: Test how the app handles failures gracefully
- **Integration tests**: Test that blueprints work together correctly

### Docker & Deployment Standards

#### Multi-Stage Dockerfile Pattern

```dockerfile
# Development stage - for local development with hot reloading
FROM base as development
ENV FLASK_ENV=development

# Production stage - optimized for production deployment
FROM base as production
# Security and performance optimizations
USER app  # Non-root execution
HEALTHCHECK --interval=30s CMD curl -f http://localhost:5000/health
```

#### Container Health Checks

- **Application health checks**: HTTP checks on `/health` endpoint
- **Database health checks**: `pg_isready` for PostgreSQL
- **Service readiness**: Proper startup probes and readiness checks

### Development Workflow

#### Adding New Features

1. **Create a new blueprint** if it's a major feature area
2. **Add routes with clear docstrings** explaining the endpoint purpose
3. **Create corresponding templates** in feature-specific directories
4. **Write tests first** or immediately after implementation
5. **Update health checks** if the feature adds critical dependencies
6. **Document any new environment variables** in `.env.example`

#### Code Review Checklist

- [ ] Functions have descriptive names and docstrings
- [ ] No hardcoded secrets or configuration
- [ ] Proper error handling with meaningful messages
- [ ] Tests cover the new functionality
- [ ] Database migrations if schema changes
- [ ] Updated documentation if adding new features

### Maintenance Standards

#### Regular Tasks

- **Update dependencies**: Keep Python packages current for security
- **Monitor health endpoints**: Set up alerts on health check failures
- **Review logs**: Regularly check application and container logs
- **Database backups**: Automated backups with the provided scripts
- **Security updates**: Apply security patches promptly

#### Performance Monitoring

- **Resource usage**: Monitor CPU, memory, and disk usage via `/health/metrics`
- **Database performance**: Monitor query performance and connection pools
- **Response times**: Track API response times and error rates
- **Scaling decisions**: Use metrics to make informed scaling decisions

This architecture ensures that anyone working on the codebase can quickly understand the purpose of each component, find the relevant code for any feature, and maintain consistency across the entire application.

## Prerequisites

- Docker and Docker Compose
- Kubernetes cluster (for K8s deployment)
- kubectl configured
- SSL certificates (for production)

## Quick Start

### Development with Docker Compose

```bash
# Clone and setup
git clone <repository>
cd awsVMvncdashboard

# Copy environment file
cp .env.example .env
# Edit .env with your configuration

# Start development environment
docker-compose up -d

# View logs
docker-compose logs -f web

# Stop services
docker-compose down
```

### Production with Docker Compose

```bash
# Copy production environment
cp .env.docker .env.prod
# Edit .env.prod with production values

# Deploy production stack
docker-compose -f docker-compose.prod.yml --env-file .env.prod up -d

# Scale web services
docker-compose -f docker-compose.prod.yml scale web=3
```

## Docker Configuration

### Multi-stage Dockerfile

- **Development stage**: Hot reloading, debug mode
- **Production stage**: Optimized, security hardened, Gunicorn WSGI server

### Services

- **web**: Flask application (Python 3.11)
- **db**: PostgreSQL 15 with persistence
- **redis**: Redis for caching/sessions
- **nginx**: Reverse proxy with SSL termination

## Kubernetes Deployment

### Quick Deploy

```bash
# Create namespace and secrets
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/secrets.yaml
kubectl apply -f k8s/configmap.yaml

# Deploy database and cache
kubectl apply -f k8s/postgres.yaml
kubectl apply -f k8s/redis.yaml

# Wait for databases to be ready
kubectl wait --for=condition=available --timeout=300s deployment/postgres -n flask-app
kubectl wait --for=condition=available --timeout=300s deployment/redis -n flask-app

# Deploy application
kubectl apply -f k8s/flask-app.yaml
kubectl apply -f k8s/nginx.yaml

# Check deployment status
kubectl get pods -n flask-app
kubectl get services -n flask-app
```

### Production Kubernetes Setup

```bash
# Update secrets with production values
kubectl create secret generic flask-secrets \
  --from-literal=SECRET_KEY="your-production-secret" \
  --from-literal=POSTGRES_PASSWORD="secure-db-password" \
  --from-literal=MAIL_USERNAME="your-email@domain.com" \
  --from-literal=MAIL_PASSWORD="your-app-password" \
  --from-literal=REDIS_PASSWORD="secure-redis-password" \
  -n flask-app

# Update image in flask-app.yaml to your registry
# Edit k8s/flask-app.yaml and change:
# image: your-registry/flask-app:latest

# Apply all configurations
kubectl apply -f k8s/
```

## Environment Configuration

### Required Environment Variables

```bash
# Application
SECRET_KEY=your-secret-key-here
FLASK_ENV=production

# Database
DATABASE_URL=postgresql://user:pass@host:5432/dbname
POSTGRES_PASSWORD=secure-password

# Email (optional)
MAIL_SERVER=smtp.gmail.com
MAIL_USERNAME=your-email@example.com
MAIL_PASSWORD=your-app-password

# Redis
REDIS_PASSWORD=secure-redis-password
```

## Security Features

### Docker Security

- Non-root user execution
- Multi-stage builds for minimal attack surface
- Security headers in Nginx
- Rate limiting on authentication endpoints

### Kubernetes Security

- Pod Security Context with non-root user
- Resource limits and requests
- Health checks for all services
- Network policies (add as needed)
- SSL/TLS termination with cert-manager

## Monitoring and Health Checks

### Health Endpoints

- `/health` - Application health status
- `/api/status` - API status and version info

### Docker Health Checks

- Application: HTTP health check on /health
- PostgreSQL: pg_isready command
- Redis: Redis ping command

### Kubernetes Probes

- **Liveness**: Detects if container needs restart
- **Readiness**: Determines if pod can receive traffic
- **Startup**: Gives extra time for slow-starting containers

## Scaling and Performance

### Horizontal Pod Autoscaler (HPA)

```bash
# HPA automatically scales based on CPU/memory usage
kubectl get hpa -n flask-app
kubectl describe hpa flask-app-hpa -n flask-app
```

### Manual Scaling

```bash
# Docker Compose
docker-compose -f docker-compose.prod.yml scale web=5

# Kubernetes
kubectl scale deployment flask-app --replicas=5 -n flask-app
```

## Database Migrations

### Docker Compose

```bash
# Run migrations
docker-compose exec web flask db upgrade

# Create migration
docker-compose exec web flask db migrate -m "description"
```

### Kubernetes

```bash
# Run migrations (one-time job)
kubectl run flask-migrate --image=your-registry/flask-app:latest \
  --env="FLASK_ENV=production" \
  --env="DATABASE_URL=postgresql://..." \
  --command -- flask db upgrade \
  -n flask-app
```

## Backup and Persistence

### PostgreSQL Backup

```bash
# Docker
docker-compose exec db pg_dump -U flask_user flask_app > backup.sql

# Kubernetes
kubectl exec -it postgres-xxx -n flask-app -- pg_dump -U flask_user flask_app > backup.sql
```

### Persistent Volumes

- PostgreSQL: 10Gi persistent volume
- Redis: 1Gi persistent volume for data persistence

## Troubleshooting

### Common Issues

```bash
# Check logs
docker-compose logs web
kubectl logs -f deployment/flask-app -n flask-app

# Check database connection
docker-compose exec web python -c "from app import db; print(db.engine.url)"

# Restart services
docker-compose restart web
kubectl rollout restart deployment/flask-app -n flask-app

# Check resource usage
kubectl top pods -n flask-app
```

### Performance Tuning

- Adjust Gunicorn workers based on CPU cores
- Configure PostgreSQL connection pooling
- Optimize Redis memory usage
- Set appropriate resource limits

## Production Checklist

### Security

- [ ] Change all default passwords
- [ ] Set strong SECRET_KEY
- [ ] Configure SSL certificates
- [ ] Enable rate limiting
- [ ] Set up monitoring alerts

### Performance

- [ ] Configure resource limits
- [ ] Set up horizontal pod autoscaling
- [ ] Optimize database queries
- [ ] Configure caching strategy
- [ ] Set up CDN for static files

### Monitoring

- [ ] Configure log aggregation
- [ ] Set up metrics collection
- [ ] Configure health check monitoring
- [ ] Set up backup procedures
- [ ] Test disaster recovery

## Converting Docker Compose to Kubernetes

The included Kubernetes manifests are structured to mirror the Docker Compose setup:

### Service Mapping

- `docker-compose.yml` services → Kubernetes Deployments
- Docker networks → Kubernetes Services
- Docker volumes → PersistentVolumeClaims
- Environment variables → ConfigMaps and Secrets

### Migration Steps

1. Build and push images to container registry
2. Update image references in K8s manifests
3. Configure secrets and configmaps
4. Deploy database services first
5. Deploy application services
6. Configure ingress and load balancing

## Commands Reference

### Development

```bash
# Start development
docker-compose up -d

# View logs
docker-compose logs -f

# Run tests
docker-compose exec web pytest

# Access database
docker-compose exec db psql -U flask_user flask_app
```

### Production

```bash
# Deploy production
docker-compose -f docker-compose.prod.yml up -d

# Scale services
docker-compose -f docker-compose.prod.yml scale web=3

# Update application
docker-compose -f docker-compose.prod.yml pull web
docker-compose -f docker-compose.prod.yml up -d web
```

### Kubernetes

```bash
# Deploy all
kubectl apply -f k8s/

# Check status
kubectl get all -n flask-app

# Port forward for testing
kubectl port-forward service/nginx-service 8080:80 -n flask-app

# Update deployment
kubectl set image deployment/flask-app flask-app=your-registry/flask-app:v2 -n flask-app
```

This setup provides a robust, scalable, and maintainable deployment pipeline suitable for development, staging, and production environments.

- add whatevr we did here to claude.md so we can rember the base like the principals and best practices for our code base to remain easy to navigate each major functionality have its on module and files and all functions should be easy to see what they are doing commenting when its complex code
