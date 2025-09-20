# Troubleshooting Guide

## Quick Diagnostics

Start troubleshooting with these quick checks:

```bash
# Check service health
curl http://localhost:8080/health

# Check containers are running
docker ps

# View recent logs
make docker-logs

# Test database connection
make db-shell
```

## Common Issues

### 1. Service Won't Start

#### Port Already in Use

**Symptoms**:
```
Error: bind: address already in use
Port 8080 is already allocated
```

**Solutions**:
```bash
# Find what's using the port
lsof -ti:8080

# Kill the process
lsof -ti:8080 | xargs kill -9

# Or use different port
docker-compose up -d --renew-anon-volumes
```

#### Docker Issues

**Symptoms**:
```
Cannot connect to the Docker daemon
docker-compose command not found
```

**Solutions**:
```bash
# Start Docker Desktop (macOS/Windows)
open -a Docker

# Install Docker Compose (Linux)
sudo apt-get install docker-compose

# Check Docker is running
docker ps
```

### 2. Database Connection Problems

#### Database Not Ready

**Symptoms**:
```
DBI connect failed: could not connect to server
Database is unavailable - sleeping
```

**Solutions**:
```bash
# Check database container
docker-compose logs postgres

# Restart database
make db-down
make db-up

# Wait for initialization
sleep 10
```

#### Wrong Database Credentials

**Symptoms**:
```
authentication failed for user "messaging_user"
database "messaging_service" does not exist
```

**Solutions**:
```bash
# Check environment variables
docker-compose config

# Reset database with clean volumes
make clean
make setup

# Manual database creation
docker-compose exec postgres createdb -U messaging_user messaging_service
```

### 3. API Errors

#### 400 Bad Request

**Symptoms**:
```json
{"error": "Missing required field: from"}
{"error": "Invalid phone number format: from"}
```

**Solutions**:
```bash
# Check request format
curl -X POST http://localhost:8080/api/messages/sms \
  -H "Content-Type: application/json" \
  -d '{
    "from": "+12016661234",
    "to": "+18045551234",
    "type": "sms",
    "body": "Test message",
    "timestamp": "2024-11-01T14:00:00Z"
  }'

# Validate phone numbers (E.164 format)
# Good: +12016661234
# Bad: 2016661234, 12016661234

# Validate email addresses
# Good: user@domain.com
# Bad: invalid-email
```

#### 404 Not Found

**Symptoms**:
```json
{"error": "Conversation not found"}
```

**Solutions**:
```bash
# List all conversations first
curl http://localhost:8080/api/conversations

# Use valid conversation ID
curl http://localhost:8080/api/conversations/1/messages
```

#### 500 Internal Server Error

This is often expected behavior from provider simulation, but can indicate real issues:

**Check logs**:
```bash
make docker-logs | grep ERROR
```

**Common causes**:
- Database connection lost
- Invalid SQL queries
- Perl compilation errors

### 4. Provider Simulation Issues

#### Understanding Mock Errors

**Expected behavior**:
- SMS: 10% chance of HTTP 500, 5% chance of HTTP 429
- MMS: 10% chance of HTTP 500, 5% chance of HTTP 429
- Email: 8% chance of HTTP 500, 3% chance of HTTP 429

**Not a bug**: These errors simulate real provider failures

**Test multiple times**:
```bash
# Run test multiple times to see different outcomes
for i in {1..5}; do
  echo "Test $i:"
  curl -X POST http://localhost:8080/api/messages/sms \
    -H "Content-Type: application/json" \
    -d '{"from":"+1234","to":"+5678","type":"sms","body":"test"}'
  echo -e "\n"
done
```

### 5. Container Issues

#### Build Failures

**Symptoms**:
```
failed to solve: process "/bin/sh -c cpanm --installdeps ." did not complete successfully
```

**Solutions**:
```bash
# Clean Docker build cache
docker system prune -f

# Rebuild from scratch
make clean
make docker-build

# Check Dockerfile syntax
docker build -t test .
```

#### Out of Disk Space

**Symptoms**:
```
no space left on device
```

**Solutions**:
```bash
# Clean Docker resources
docker system prune -a

# Remove unused volumes
docker volume prune

# Check disk usage
df -h
```

## Debugging Techniques

### Enable Debug Logging

```bash
# Set debug mode
export MOJO_MODE=development

# View detailed logs
make docker-logs | grep -i debug
```

### Database Debugging

```bash
# Connect to database
make db-shell

# Check table contents
SELECT COUNT(*) FROM conversations;
SELECT COUNT(*) FROM messages;

# View recent messages
SELECT m.id, m.message_type, m.direction, m.from_address, m.to_address, m.created_at
FROM messages m
ORDER BY m.created_at DESC
LIMIT 10;

# Check conversation grouping
SELECT c.id, c.participants, COUNT(m.id) as message_count
FROM conversations c
LEFT JOIN messages m ON c.id = m.conversation_id
GROUP BY c.id, c.participants;
```

### Application Debugging

```perl
# Add debug prints to code
use Data::Dumper;
warn "Request data: " . Dumper($request_data);

# Check variable values
warn "Message ID: $message_id";
warn "Provider response: " . Dumper($provider_response);
```

### Network Debugging

```bash
# Check if service is listening
netstat -ln | grep 8080

# Test internal container communication
docker-compose exec messaging-service curl http://localhost:8080/health

# Check container networking
docker network ls
docker network inspect messaging-service_messaging-network
```

## Performance Issues

### Slow API Responses

**Diagnosis**:
```bash
# Time API calls
time curl http://localhost:8080/api/conversations

# Check database performance
make db-shell
\timing on
SELECT COUNT(*) FROM messages;
```

**Solutions**:
- Check database indexes are created
- Monitor database connection pool
- Consider query optimization

### High Memory Usage

**Diagnosis**:
```bash
# Check container memory usage
docker stats

# Check system resources
top
htop
```

**Solutions**:
```bash
# Set memory limits
# In docker-compose.yml:
services:
  messaging-service:
    mem_limit: 512m
```

### Database Performance

**Check slow queries**:
```sql
-- Enable query logging
SET log_statement = 'all';
SET log_min_duration_statement = 1000; -- Log queries > 1s

-- Check table sizes
SELECT schemaname, tablename, pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size
FROM pg_tables
WHERE schemaname = 'public';

-- Check index usage
SELECT schemaname, tablename, attname, n_distinct, correlation
FROM pg_stats
WHERE schemaname = 'public';
```

## Recovery Procedures

### Reset Everything

```bash
# Nuclear option - reset everything
make clean
docker system prune -a
make setup
```

### Reset Database Only

```bash
# Keep application, reset database
make db-down
docker volume rm messaging-service_postgres_data
make db-up
sleep 10  # Wait for initialization
```

### Reset Application Only

```bash
# Keep database, restart application
docker-compose restart messaging-service
make docker-logs
```

## Environment-Specific Issues

### macOS Issues

**Permission errors**:
```bash
# Fix Docker permissions
sudo chown -R $(whoami) ~/.docker

# Fix script permissions
chmod +x bin/start.sh docker-entrypoint.sh
```

**PostgreSQL client missing**:
```bash
# Install PostgreSQL client
brew install postgresql@15
export PATH="/opt/homebrew/opt/postgresql@15/bin:$PATH"
```

### Linux Issues

**Docker permission denied**:
```bash
# Add user to docker group
sudo usermod -aG docker $USER

# Re-login or use newgrp
newgrp docker
```

**Missing dependencies**:
```bash
# Ubuntu/Debian
sudo apt-get install build-essential libpq-dev postgresql-client

# CentOS/RHEL
sudo yum install gcc postgresql-devel postgresql
```

### Windows Issues

**Line ending problems**:
```bash
# Fix line endings in scripts
dos2unix bin/start.sh
dos2unix docker-entrypoint.sh
```

**Docker Desktop issues**:
- Ensure Docker Desktop is running
- Check WSL2 backend is enabled
- Increase memory allocation in Docker Desktop settings

## Monitoring & Alerts

### Health Check Monitoring

```bash
# Simple health check script
#!/bin/bash
if curl -f http://localhost:8080/health > /dev/null 2>&1; then
  echo "Service healthy"
  exit 0
else
  echo "Service unhealthy"
  exit 1
fi
```

### Log Monitoring

```bash
# Monitor for errors
tail -f /var/log/messaging-service.log | grep ERROR

# Monitor API response times
docker-compose logs messaging-service | grep -E "HTTP.*[0-9]{3}" | tail -10
```

### Database Monitoring

```sql
-- Check active connections
SELECT count(*) FROM pg_stat_activity;

-- Check database size
SELECT pg_size_pretty(pg_database_size('messaging_service'));

-- Check longest running queries
SELECT pid, now() - pg_stat_activity.query_start AS duration, query
FROM pg_stat_activity
WHERE (now() - pg_stat_activity.query_start) > interval '5 minutes';
```

## Getting Help

### Collect Diagnostic Information

Before asking for help, gather this information:

```bash
# System information
uname -a
docker --version
docker-compose --version

# Service status
docker ps -a
make docker-logs > service.log

# Database status
make db-shell -c "\l"  # List databases
make db-shell -c "\dt" # List tables

# Test results
make test > test_results.log 2>&1
```

### Log Analysis

```bash
# Search for specific errors
grep -i "error\|exception\|fail" service.log

# Check database connection attempts
grep -i "database\|connect\|pg" service.log

# Monitor provider responses
grep -i "provider\|sms\|email" service.log
```

### Performance Profiling

```bash
# Time critical operations
time make test

# Monitor resource usage during load
watch 'docker stats --no-stream'

# Check database query performance
make db-shell
\timing on
SELECT COUNT(*) FROM messages WHERE created_at > NOW() - INTERVAL '1 hour';
```

Remember: Many "errors" in the logs are expected behavior from the mock provider simulation. Always check if the error is part of the designed functionality before investigating further.