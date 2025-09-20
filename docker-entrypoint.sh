#!/bin/bash
set -e

echo "Starting messaging service..."
echo "Environment: ${MOJO_MODE:-development}"

# Wait for database to be ready
echo "Waiting for database to be ready..."
until pg_isready -h postgres -p 5432 -U messaging_user; do
    echo "Database is unavailable - sleeping"
    sleep 2
done

echo "Database is ready!"

# Execute the main command
exec "$@"