.PHONY: setup run test clean help db-up db-down db-logs db-shell docker-build docker-run docker-stop docker-logs

help:
	@echo "Available commands:"
	@echo "  setup        - Set up the project environment and start services"
	@echo "  run          - Run the application locally (native)"
	@echo "  docker-build - Build the Docker containers"
	@echo "  docker-run   - Run the application in Docker containers"
	@echo "  docker-stop  - Stop all Docker containers"
	@echo "  docker-logs  - Show application logs from Docker"
	@echo "  test         - Run tests against running service"
	@echo "  clean        - Clean up temporary files and stop containers"
	@echo "  db-up        - Start the PostgreSQL database only"
	@echo "  db-down      - Stop the PostgreSQL database"
	@echo "  db-logs      - Show database logs"
	@echo "  db-shell     - Connect to the database shell"
	@echo "  help         - Show this help message"

setup: docker-build
	@echo "Setting up the project with Docker..."
	@echo "Building and starting all services..."
	@docker-compose up -d
	@echo "Waiting for services to be ready..."
	@sleep 10
	@echo "Setup complete! Services are running in Docker."

run:
	@echo "Running the application locally (native mode)..."
	@./bin/start.sh

docker-build:
	@echo "Building Docker containers..."
	@docker-compose build

docker-run:
	@echo "Starting application in Docker..."
	@docker-compose up -d
	@echo "Application is running at http://localhost:8080"
	@echo "Use 'make docker-logs' to view logs"

docker-stop:
	@echo "Stopping Docker containers..."
	@docker-compose down

docker-logs:
	@echo "Showing application logs..."
	@docker-compose logs -f messaging-service

test:
	@echo "Running tests..."
	@echo "Ensuring services are running..."
	@docker-compose up -d
	@echo "Waiting for services to be ready..."
	@sleep 5
	@echo "Running test script..."
	@./bin/test.sh

clean:
	@echo "Cleaning up..."
	@echo "Stopping and removing containers..."
	@docker-compose down -v
	@echo "Removing Docker images..."
	@docker-compose down --rmi all 2>/dev/null || true
	@echo "Removing any temporary files..."
	@rm -rf *.log *.tmp

db-up:
	@echo "Starting PostgreSQL database..."
	@docker-compose up -d postgres

db-down:
	@echo "Stopping PostgreSQL database..."
	@docker-compose stop postgres

db-logs:
	@echo "Showing database logs..."
	@docker-compose logs -f postgres

db-shell:
	@echo "Connecting to database shell..."
	@docker-compose exec postgres psql -U messaging_user -d messaging_service