#!/bin/bash
set -e

# Configuration
BACKUP_DIR="./backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="backup_${TIMESTAMP}.sql"

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

echo "Starting database backup..."

# Backup database using docker-compose
if [ -f "docker-compose.yml" ]; then
    echo "Using docker-compose for backup..."
    docker-compose exec -T db pg_dump -U flask_user flask_app > "$BACKUP_DIR/$BACKUP_FILE"
elif command -v kubectl &> /dev/null; then
    echo "Using kubectl for backup..."
    POD_NAME=$(kubectl get pods -n flask-app -l app=postgres -o jsonpath='{.items[0].metadata.name}')
    kubectl exec "$POD_NAME" -n flask-app -- pg_dump -U flask_user flask_app > "$BACKUP_DIR/$BACKUP_FILE"
else
    echo "Error: Neither docker-compose nor kubectl found"
    exit 1
fi

# Compress backup
gzip "$BACKUP_DIR/$BACKUP_FILE"
BACKUP_FILE="${BACKUP_FILE}.gz"

echo "Database backup completed: $BACKUP_DIR/$BACKUP_FILE"

# Keep only last 7 days of backups
find "$BACKUP_DIR" -name "backup_*.sql.gz" -mtime +7 -delete

echo "Old backups cleaned up (kept last 7 days)"