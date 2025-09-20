# Development Guide

## Getting Started

### Prerequisites

- **Docker & Docker Compose** (for database and containerized development)
- **Perl 5.34+** (for native development)
- **PostgreSQL client tools** (for database interaction)
- **Make** (for convenience commands)

### Quick Setup

```bash
# Clone the repository
git clone https://github.com/mfannan/hatch-interview.git
cd hatch-interview

# Setup everything with Docker
make setup

# Or for native development
make db-up  # Start database only
make run    # Run Perl application natively
```

## Development Workflow

### Docker Development (Recommended)

Complete containerized development environment:

```bash
# Build and start all services
make docker-run

# View application logs
make docker-logs

# Run tests
make test

# Stop services
make docker-stop
```

### Native Development

For faster iteration and debugging:

```bash
# Start database in Docker
make db-up

# Install Perl dependencies (macOS example)
brew install postgresql@15
export PATH="/opt/homebrew/opt/postgresql@15/bin:$PATH"
cpanm --installdeps .

# Run application natively
perl messaging_service.pl daemon -l http://*:8080
```

## Project Structure

```
├── messaging_service.pl           # Main application entry point
├── cpanfile                      # Perl dependencies
├── init.sql                      # Database schema
├── Dockerfile                    # Container definition
├── docker-compose.yml            # Multi-service setup
├── docker-entrypoint.sh          # Container startup script
├── Makefile                      # Development commands
├── bin/
│   ├── start.sh                  # Application startup
│   └── test.sh                   # API test suite
├── lib/MessagingService/
│   ├── Model/
│   │   ├── Database.pm           # Database operations
│   │   └── MockProviders.pm      # Provider simulations
│   └── Controller/
│       ├── Messages.pm           # Outbound messaging
│       ├── Webhooks.pm          # Inbound webhooks
│       └── Conversations.pm     # Conversation management
└── docs/                         # Documentation
```

## Architecture Overview

### Application Layer
- **Mojolicious::Lite** - Web framework
- **Controllers** - Handle HTTP requests/responses
- **Models** - Business logic and data access

### Data Layer
- **PostgreSQL** - Primary database
- **Conversations** - Groups messages by participants
- **Messages** - Stores all message data with relationships

### External Layer
- **Mock Providers** - Simulate SMS/MMS/Email services
- **Error Simulation** - Random failures for testing

## Development Commands

### Make Targets

```bash
make help           # Show all available commands
make setup          # Full setup with Docker
make run            # Run natively (requires local Perl)
make docker-build   # Build Docker containers
make docker-run     # Start containerized services
make docker-stop    # Stop containers
make docker-logs    # View application logs
make test           # Run API test suite
make db-up          # Start database only
make db-down        # Stop database
make db-shell       # Connect to database
make clean          # Clean up everything
```

### Direct Commands

```bash
# Run application with debug logging
MOJO_MODE=development perl messaging_service.pl daemon -l http://*:8080

# Run specific tests
curl -X POST http://localhost:8080/api/messages/sms -H "Content-Type: application/json" -d '{"from":"+1234","to":"+5678","type":"sms","body":"test"}'

# Database operations
docker-compose exec postgres psql -U messaging_user messaging_service
```

## Code Organization

### Controllers

Each controller handles specific functionality:

```perl
# lib/MessagingService/Controller/Messages.pm
package MessagingService::Controller::Messages;

sub send_sms {
    my ($self, $c) = @_;
    # Validate input
    # Call provider
    # Store in database
    # Return response
}
```

### Models

Database and business logic:

```perl
# lib/MessagingService/Model/Database.pm
package MessagingService::Model::Database;

sub create_message {
    my ($self, $params) = @_;
    # Find/create conversation
    # Insert message
    # Return message ID
}
```

### Mock Providers

Simulate external services:

```perl
# lib/MessagingService/Model/MockProviders.pm
sub send_sms {
    my ($self, $data) = @_;
    # Simulate random errors
    # Return success/failure
}
```

## Database Development

### Schema Management

The database schema is defined in `init.sql`:

```sql
-- Conversations with participant arrays
CREATE TABLE conversations (
    id SERIAL PRIMARY KEY,
    participants TEXT[] NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Messages with full metadata
CREATE TABLE messages (
    id SERIAL PRIMARY KEY,
    conversation_id INTEGER NOT NULL REFERENCES conversations(id),
    message_type VARCHAR(20) NOT NULL,
    direction VARCHAR(10) NOT NULL,
    from_address TEXT NOT NULL,
    to_address TEXT NOT NULL,
    body TEXT,
    attachments JSONB DEFAULT '[]',
    provider_id TEXT,
    timestamp TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Database Operations

```bash
# Connect to database
make db-shell

# View tables
\dt

# Query conversations
SELECT * FROM conversations;

# Query messages with conversation info
SELECT c.participants, m.message_type, m.body
FROM conversations c
JOIN messages m ON c.id = m.conversation_id
ORDER BY m.created_at DESC;

# Reset database
make clean
make docker-run
```

### Adding New Features

Example: Adding message status tracking

1. **Update Schema** (`init.sql`):
```sql
ALTER TABLE messages ADD COLUMN status VARCHAR(20) DEFAULT 'pending';
```

2. **Update Model** (`Database.pm`):
```perl
sub update_message_status {
    my ($self, $message_id, $status) = @_;
    my $sth = $self->dbh->prepare('UPDATE messages SET status = ? WHERE id = ?');
    $sth->execute($status, $message_id);
}
```

3. **Update Controller** (`Messages.pm`):
```perl
# After provider response
$self->{db}->update_message_status($message_id, 'sent');
```

## Testing

### Test Suite

The `bin/test.sh` script provides comprehensive API testing:

```bash
# Run all tests
make test

# Run specific test manually
curl -X POST http://localhost:8080/api/messages/sms \
  -H "Content-Type: application/json" \
  -d '{"from":"+1234","to":"+5678","type":"sms","body":"test"}'
```

### Adding New Tests

Add to `bin/test.sh`:

```bash
# Test new endpoint
echo "Testing new feature..."
curl -X POST "$BASE_URL/api/new-endpoint" \
  -H "$CONTENT_TYPE" \
  -d '{"test": "data"}' \
  -w "\nStatus: %{http_code}\n\n"
```

### Manual Testing

```bash
# Test error handling
curl -X POST http://localhost:8080/api/messages/sms \
  -H "Content-Type: application/json" \
  -d '{"invalid": "data"}'

# Test conversation grouping
curl http://localhost:8080/api/conversations

# Test message retrieval
curl http://localhost:8080/api/conversations/1/messages
```

## Debugging

### Application Debugging

```bash
# Enable debug mode
export MOJO_MODE=development

# View detailed logs
make docker-logs

# Debug database queries
# Add to Database.pm:
$self->dbh->do("SET log_statement = 'all'");
```

### Common Debug Points

```perl
# Add debugging to controllers
use Data::Dumper;
warn "Request data: " . Dumper($request_data);

# Database debugging
warn "SQL: $sql";
warn "Params: " . join(', ', @params);

# Provider debugging
warn "Provider response: " . Dumper($provider_response);
```

### Error Investigation

```bash
# Check application logs
docker-compose logs messaging-service

# Check database logs
docker-compose logs postgres

# Check database state
make db-shell
SELECT * FROM messages ORDER BY created_at DESC LIMIT 5;
```

## Performance Considerations

### Database Optimization

- Use indexes for frequent queries
- Consider message table partitioning by date
- Monitor query performance with `EXPLAIN`

### Application Optimization

- Connection pooling for high load
- Async processing for webhooks
- Caching for conversation lookups

### Memory Management

```perl
# Avoid memory leaks in long-running processes
sub cleanup_resources {
    # Close database connections
    # Clear large data structures
}
```

## Code Style

### Perl Best Practices

```perl
# Use strict and warnings
use strict;
use warnings;

# Proper error handling
use Try::Tiny;

try {
    # risky operation
} catch {
    # handle error
    warn "Error: $_";
};

# Clear variable names
my $conversation_id = $self->find_conversation($from, $to);
my $message_data = $self->parse_request($c->req->json);
```

### Naming Conventions

- **Packages**: `MessagingService::Controller::Messages`
- **Subroutines**: `send_sms`, `create_message`
- **Variables**: `$conversation_id`, `$provider_response`
- **Database**: `snake_case` for tables and columns

## Contributing

### Pull Request Process

1. Create feature branch from `main`
2. Make changes with tests
3. Update documentation
4. Submit pull request

### Code Review Checklist

- [ ] Tests pass (`make test`)
- [ ] Code follows style guidelines
- [ ] Documentation updated
- [ ] No security vulnerabilities
- [ ] Performance considerations addressed

## Environment Setup

### macOS Development

```bash
# Install dependencies
brew install postgresql@15 perl cpanminus

# Set environment
export PATH="/opt/homebrew/opt/postgresql@15/bin:$PATH"
export LDFLAGS="-L/opt/homebrew/opt/postgresql@15/lib"
export CPPFLAGS="-I/opt/homebrew/opt/postgresql@15/include"

# Install Perl modules
cpanm --installdeps .
```

### Linux Development

```bash
# Ubuntu/Debian
sudo apt-get install postgresql-client libpq-dev build-essential cpanminus

# Install Perl modules
cpanm --installdeps .
```

### Docker Development

No local dependencies required - everything runs in containers:

```bash
make docker-run
```