# Deployment Guide

## Quick Start

Get the messaging service running in under 5 minutes:

```bash
git clone https://github.com/mfannan/hatch-interview.git
cd hatch-interview
make setup
```

This will:
1. Build Docker containers
2. Start PostgreSQL database
3. Start the messaging service
4. Run health checks

The service will be available at `http://localhost:8080`

## Prerequisites

### Required Software
- **Docker** (20.10+) and **Docker Compose** (2.0+)
- **Make** (for convenience commands)
- **curl** (for testing)

### System Requirements
- **Memory:** 512MB minimum, 1GB recommended
- **Disk:** 2GB free space
- **Network:** Ports 8080 and 5432 available

## Deployment Options

### Option 1: Docker Compose (Recommended)

Complete containerized deployment with PostgreSQL:

```bash
# Clone repository
git clone https://github.com/mfannan/hatch-interview.git
cd hatch-interview

# Start all services
make docker-run

# View logs
make docker-logs

# Stop services
make docker-stop
```

### Option 2: Native Perl (Development)

Run Perl application natively with Docker PostgreSQL:

```bash
# Start database only
make db-up

# Install Perl dependencies (macOS with Homebrew)
brew install postgresql@15
export PATH="/opt/homebrew/opt/postgresql@15/bin:$PATH"
export LDFLAGS="-L/opt/homebrew/opt/postgresql@15/lib"
export CPPFLAGS="-I/opt/homebrew/opt/postgresql@15/include"

# Install Perl modules
cpanm --installdeps .

# Run application
make run
```

### Option 3: Production Docker

For production deployment with environment overrides:

```bash
# Create production environment file
cat > .env.prod << EOF
MOJO_MODE=production
DB_HOST=your-postgres-host
DB_PORT=5432
DB_NAME=messaging_service
DB_USER=messaging_user
DB_PASSWORD=your-secure-password
EOF

# Deploy with production settings
docker-compose --env-file .env.prod up -d
```

## Environment Variables

### Application Configuration
- `MOJO_MODE` - Application mode: `development` (default) or `production`
- `PERL5LIB` - Perl library path (set to `/app/lib` in container)

### Database Configuration
- `DB_HOST` - PostgreSQL host (default: `postgres` in Docker, `localhost` native)
- `DB_PORT` - PostgreSQL port (default: `5432`)
- `DB_NAME` - Database name (default: `messaging_service`)
- `DB_USER` - Database username (default: `messaging_user`)
- `DB_PASSWORD` - Database password (default: `messaging_password`)

## Database Setup

### Automatic Initialization

The PostgreSQL container automatically runs `init.sql` on first startup, creating:
- Tables: `conversations`, `messages`
- Indexes for performance
- Functions for conversation management
- Triggers for timestamp updates

### Manual Database Setup

If using external PostgreSQL:

```sql
-- Connect to PostgreSQL
psql -h your-host -U your-user -d your-database

-- Run initialization script
\i init.sql
```

### Database Schema

```sql
-- Conversations table
CREATE TABLE conversations (
    id SERIAL PRIMARY KEY,
    participants TEXT[] NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Messages table
CREATE TABLE messages (
    id SERIAL PRIMARY KEY,
    conversation_id INTEGER NOT NULL REFERENCES conversations(id),
    message_type VARCHAR(20) NOT NULL CHECK (message_type IN ('sms', 'mms', 'email')),
    direction VARCHAR(10) NOT NULL CHECK (direction IN ('inbound', 'outbound')),
    from_address TEXT NOT NULL,
    to_address TEXT NOT NULL,
    body TEXT,
    attachments JSONB DEFAULT '[]',
    provider_id TEXT,
    timestamp TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

## Verification & Testing

### Health Check

```bash
curl http://localhost:8080/health
# Expected: {"status":"ok","timestamp":1699027200}
```

### Run Test Suite

```bash
make test
# Runs comprehensive API tests
```

### Manual API Testing

```bash
# Send SMS
curl -X POST http://localhost:8080/api/messages/sms \
  -H "Content-Type: application/json" \
  -d '{
    "from": "+12016661234",
    "to": "+18045551234",
    "type": "sms",
    "body": "Hello World!",
    "timestamp": "2024-11-01T14:00:00Z"
  }'

# List conversations
curl http://localhost:8080/api/conversations
```

## Monitoring & Logs

### Application Logs

```bash
# Docker logs
make docker-logs

# Database logs
make db-logs

# Follow logs in real-time
docker-compose logs -f messaging-service
```

### Log Levels

- **trace** - HTTP requests and routing
- **info** - Application startup and health
- **error** - Application errors and exceptions

### Health Monitoring

The application includes Docker health checks:

```bash
# Check container health
docker ps

# Manual health check
curl -f http://localhost:8080/health || echo "Service down"
```

## Scaling & Performance

### Horizontal Scaling

Scale the messaging service:

```bash
docker-compose up -d --scale messaging-service=3
```

Add a load balancer (nginx, HAProxy) in front of multiple instances.

### Database Performance

For high volume:
- Use connection pooling
- Add read replicas
- Consider partitioning messages table by date
- Monitor index usage

### Resource Limits

Set container resource limits:

```yaml
# docker-compose.yml
services:
  messaging-service:
    deploy:
      resources:
        limits:
          memory: 512M
          cpus: '0.5'
```

## Security Considerations

### Production Checklist

- [ ] Change default database password
- [ ] Use environment variables for secrets
- [ ] Enable SSL/TLS for database connections
- [ ] Add authentication to API endpoints
- [ ] Use HTTPS with reverse proxy
- [ ] Enable request rate limiting
- [ ] Set up log aggregation
- [ ] Configure monitoring alerts

### Network Security

```yaml
# Restrict external access
services:
  postgres:
    ports: []  # Remove external port exposure
    networks:
      - internal

networks:
  internal:
    internal: true  # No external access
```

## Backup & Recovery

### Database Backup

```bash
# Create backup
docker-compose exec postgres pg_dump -U messaging_user messaging_service > backup.sql

# Restore backup
docker-compose exec -T postgres psql -U messaging_user messaging_service < backup.sql
```

### Automated Backups

Set up scheduled backups:

```bash
# Add to crontab
0 2 * * * cd /path/to/messaging-service && docker-compose exec postgres pg_dump -U messaging_user messaging_service > "backup-$(date +\%Y\%m\%d).sql"
```

## Troubleshooting

### Common Issues

**Port already in use:**
```bash
# Find and kill process using port 8080
lsof -ti:8080 | xargs kill -9
```

**Database connection failed:**
```bash
# Check database is running
make db-logs

# Test connection
docker-compose exec postgres psql -U messaging_user messaging_service
```

**Permission denied:**
```bash
# Fix script permissions
chmod +x bin/start.sh docker-entrypoint.sh
```

### Debug Mode

Enable verbose logging:

```bash
# Set debug environment
export MOJO_MODE=development
make run
```

## Upgrading

### Application Updates

```bash
# Pull latest changes
git pull origin main

# Rebuild containers
make docker-build

# Restart services
make docker-stop
make docker-run
```

### Database Migrations

For schema changes, create migration scripts:

```bash
# Example migration
cat > migrations/001_add_index.sql << EOF
CREATE INDEX IF NOT EXISTS idx_messages_created_at ON messages(created_at);
EOF

# Apply migration
docker-compose exec postgres psql -U messaging_user messaging_service -f /app/migrations/001_add_index.sql
```