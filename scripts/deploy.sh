#!/bin/bash
set -e

# Configuration
IMAGE_NAME="flask-app"
TAG="${1:-latest}"
ENVIRONMENT="${2:-production}"

echo "Deploying Flask application..."
echo "Image: $IMAGE_NAME:$TAG"
echo "Environment: $ENVIRONMENT"

# Build production image
echo "Building production image..."
docker build --target production -t "$IMAGE_NAME:$TAG" .

# Deploy based on environment
if [ "$ENVIRONMENT" = "docker" ]; then
    echo "Deploying with Docker Compose..."

    # Check if production compose file exists
    if [ ! -f "docker-compose.prod.yml" ]; then
        echo "Error: docker-compose.prod.yml not found"
        exit 1
    fi

    # Pull latest images and restart
    docker-compose -f docker-compose.prod.yml pull
    docker-compose -f docker-compose.prod.yml up -d --force-recreate

    echo "Waiting for services to be healthy..."
    sleep 10

    # Health check
    if curl -s http://localhost/health > /dev/null; then
        echo "✅ Deployment successful! Application is healthy."
    else
        echo "❌ Deployment failed! Application is not responding."
        exit 1
    fi

elif [ "$ENVIRONMENT" = "kubernetes" ]; then
    echo "Deploying to Kubernetes..."

    # Check if kubectl is available
    if ! command -v kubectl &> /dev/null; then
        echo "Error: kubectl not found"
        exit 1
    fi

    # Apply Kubernetes manifests
    kubectl apply -f k8s/namespace.yaml
    kubectl apply -f k8s/secrets.yaml
    kubectl apply -f k8s/configmap.yaml
    kubectl apply -f k8s/postgres.yaml
    kubectl apply -f k8s/redis.yaml

    echo "Waiting for databases to be ready..."
    kubectl wait --for=condition=available --timeout=300s deployment/postgres -n flask-app
    kubectl wait --for=condition=available --timeout=300s deployment/redis -n flask-app

    # Update image in deployment
    kubectl set image deployment/flask-app flask-app="$IMAGE_NAME:$TAG" -n flask-app
    kubectl apply -f k8s/flask-app.yaml
    kubectl apply -f k8s/nginx.yaml

    # Wait for rollout
    kubectl rollout status deployment/flask-app -n flask-app

    echo "✅ Kubernetes deployment successful!"
    kubectl get pods -n flask-app

else
    echo "Error: Unknown environment '$ENVIRONMENT'. Use 'docker' or 'kubernetes'"
    exit 1
fi

echo "Deployment completed successfully!"