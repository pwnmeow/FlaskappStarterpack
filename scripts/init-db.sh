#!/bin/bash
set -e

echo "Initializing Flask application database..."

# Wait for database to be ready
echo "Waiting for database..."
while ! python -c "from app import create_app, db; app = create_app(); app.app_context().push(); db.engine.execute('SELECT 1')" > /dev/null 2>&1; do
    echo "Database not ready, waiting..."
    sleep 2
done

echo "Database is ready!"

# Initialize database
echo "Creating database tables..."
python -c "
from app import create_app, db
from app.models import User

app = create_app()
with app.app_context():
    db.create_all()
    print('Database tables created successfully!')
"

echo "Database initialization complete!"