#!/bin/bash

set -e

echo "Starting the messaging service..."
echo "Environment: ${ENV:-development}"

# Install dependencies manually if cpanm is not available
if command -v cpanm &> /dev/null; then
    echo "Installing Perl dependencies with cpanm..."
    cpanm --installdeps .
else
    echo "cpanm not available, attempting to use system perl with available modules..."
    echo "Note: You may need to install missing Perl modules manually"
fi

# Wait for database to be ready
echo "Waiting for database to be ready..."
until pg_isready -h localhost -p 5432 -U messaging_user; do
    echo "Database is unavailable - sleeping"
    sleep 1
done

echo "Database is ready!"

# Start the Perl application on port 8080
echo "Starting Perl messaging service on port 8080..."
cd "$(dirname "$0")/.."
perl messaging_service.pl daemon -l http://*:8080 