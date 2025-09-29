.PHONY: help build build-prod run run-prod test clean logs shell migrate backup restore deploy-k8s

# Variables
IMAGE_NAME := flask-app
TAG := latest
REGISTRY := your-registry.com
NAMESPACE := flask-app

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Build development Docker image
	docker build --target development -t $(IMAGE_NAME):dev .

build-prod: ## Build production Docker image
	docker build --target production -t $(IMAGE_NAME):$(TAG) .

run: ## Start development environment
	docker-compose up -d
	@echo "Application running at http://localhost:5000"

run-prod: ## Start production environment
	docker-compose -f docker-compose.prod.yml up -d
	@echo "Production application running"

stop: ## Stop all services
	docker-compose down
	docker-compose -f docker-compose.prod.yml down

test: ## Run tests
	docker-compose exec web pytest -v
	docker-compose exec web pytest --cov=app tests/

clean: ## Clean up Docker resources
	docker-compose down -v --remove-orphans
	docker-compose -f docker-compose.prod.yml down -v --remove-orphans
	docker system prune -f

logs: ## View application logs
	docker-compose logs -f web

logs-prod: ## View production logs
	docker-compose -f docker-compose.prod.yml logs -f web

shell: ## Access application shell
	docker-compose exec web /bin/bash

shell-prod: ## Access production application shell
	docker-compose -f docker-compose.prod.yml exec web /bin/bash

migrate: ## Run database migrations
	docker-compose exec web flask db upgrade

migrate-create: ## Create new migration
	docker-compose exec web flask db migrate -m "$(MSG)"

backup: ## Backup database
	docker-compose exec db pg_dump -U flask_user flask_app > backups/backup_$(shell date +%Y%m%d_%H%M%S).sql

restore: ## Restore database from backup
	@echo "Usage: make restore FILE=backup_file.sql"
	docker-compose exec -T db psql -U flask_user flask_app < $(FILE)

# Kubernetes targets
deploy-k8s: ## Deploy to Kubernetes
	kubectl apply -f k8s/namespace.yaml
	kubectl apply -f k8s/secrets.yaml
	kubectl apply -f k8s/configmap.yaml
	kubectl apply -f k8s/postgres.yaml
	kubectl apply -f k8s/redis.yaml
	@echo "Waiting for databases to be ready..."
	kubectl wait --for=condition=available --timeout=300s deployment/postgres -n $(NAMESPACE)
	kubectl wait --for=condition=available --timeout=300s deployment/redis -n $(NAMESPACE)
	kubectl apply -f k8s/flask-app.yaml
	kubectl apply -f k8s/nginx.yaml

status-k8s: ## Check Kubernetes deployment status
	kubectl get all -n $(NAMESPACE)

logs-k8s: ## View Kubernetes logs
	kubectl logs -f deployment/flask-app -n $(NAMESPACE)

scale-k8s: ## Scale Kubernetes deployment
	@echo "Usage: make scale-k8s REPLICAS=3"
	kubectl scale deployment flask-app --replicas=$(REPLICAS) -n $(NAMESPACE)

delete-k8s: ## Delete Kubernetes deployment
	kubectl delete namespace $(NAMESPACE)

# Registry targets
push: build-prod ## Push image to registry
	docker tag $(IMAGE_NAME):$(TAG) $(REGISTRY)/$(IMAGE_NAME):$(TAG)
	docker push $(REGISTRY)/$(IMAGE_NAME):$(TAG)

pull: ## Pull image from registry
	docker pull $(REGISTRY)/$(IMAGE_NAME):$(TAG)

# Development helpers
format: ## Format code with black
	docker-compose exec web black app/ tests/

lint: ## Lint code with flake8
	docker-compose exec web flake8 app/ tests/

type-check: ## Type check with mypy
	docker-compose exec web mypy app/

security-scan: ## Security scan with bandit
	docker-compose exec web bandit -r app/

install-dev: ## Install development dependencies
	pip install black flake8 mypy bandit pre-commit
	pre-commit install

# Monitoring
health: ## Check application health
	curl -s http://localhost:5000/health | jq .

metrics: ## Get application metrics
	curl -s http://localhost:5000/health/metrics | jq .

# Documentation
docs: ## Generate documentation
	@echo "Documentation available in CLAUDE.md"

# Production helpers
update-prod: ## Update production deployment
	docker-compose -f docker-compose.prod.yml pull
	docker-compose -f docker-compose.prod.yml up -d --force-recreate

ssl-setup: ## Setup SSL certificates (placeholder)
	@echo "Configure SSL certificates in ssl/ directory"
	@echo "Update nginx.prod.conf with your domain"

monitor-prod: ## Monitor production services
	docker-compose -f docker-compose.prod.yml ps
	docker-compose -f docker-compose.prod.yml logs --tail=50