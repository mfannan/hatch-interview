# Architecture Documentation

## System Overview

The Messaging Service is a unified communication platform that provides REST APIs for sending and receiving messages across multiple providers (SMS, MMS, Email). The system automatically groups messages into conversations and provides a consistent interface regardless of the underlying provider.

## High-Level Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Client Apps   │    │   Providers     │    │   Database      │
│                 │    │                 │    │                 │
│ • Web Apps      │    │ • SMS Provider  │    │ • PostgreSQL    │
│ • Mobile Apps   │    │ • MMS Provider  │    │ • Conversations │
│ • Webhooks      │    │ • Email Provider│    │ • Messages      │
└─────────┬───────┘    └─────────┬───────┘    └─────────┬───────┘
          │                      │                      │
          │ HTTP/JSON            │ HTTP/JSON            │ SQL
          │                      │                      │
          ▼                      ▼                      ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Messaging Service                            │
│                                                                 │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐            │
│  │    API      │  │ Controllers │  │   Models    │            │
│  │ Endpoints   │  │             │  │             │            │
│  │             │  │ • Messages  │  │ • Database  │            │
│  │ • REST API  │  │ • Webhooks  │  │ • Providers │            │
│  │ • Health    │  │ • Convs     │  │             │            │
│  └─────────────┘  └─────────────┘  └─────────────┘            │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## Component Architecture

### 1. API Layer (Mojolicious::Lite)

**Entry Point**: `messaging_service.pl`

The API layer handles HTTP requests and provides RESTful endpoints:

```perl
# Main application file
use Mojolicious::Lite -signatures;

# Message sending endpoints
post '/api/messages/sms' => sub ($c) {
    $c->messages_controller->send_sms($c);
};

post '/api/messages/email' => sub ($c) {
    $c->messages_controller->send_email($c);
};

# Webhook endpoints
post '/api/webhooks/sms' => sub ($c) {
    $c->webhooks_controller->receive_sms($c);
};

# Conversation endpoints
get '/api/conversations' => sub ($c) {
    $c->conversations_controller->list_conversations($c);
};
```

**Responsibilities**:
- HTTP request/response handling
- Route definition and matching
- Request validation and parsing
- Response formatting
- Error handling and status codes
- CORS configuration

### 2. Controller Layer

Controllers implement business logic for specific domains:

#### Messages Controller (`MessagingService::Controller::Messages`)

Handles outbound message sending:

```perl
sub send_sms {
    my ($self, $c) = @_;

    # 1. Validate request
    # 2. Call provider
    # 3. Store in database
    # 4. Return response
}
```

#### Webhooks Controller (`MessagingService::Controller::Webhooks`)

Processes inbound messages from providers:

```perl
sub receive_sms {
    my ($self, $c) = @_;

    # 1. Validate webhook data
    # 2. Store message
    # 3. Update conversation
    # 4. Return acknowledgment
}
```

#### Conversations Controller (`MessagingService::Controller::Conversations`)

Manages conversation retrieval:

```perl
sub list_conversations {
    my ($self, $c) = @_;

    # 1. Get pagination params
    # 2. Query database
    # 3. Format response
    # 4. Return conversations
}
```

### 3. Model Layer

#### Database Model (`MessagingService::Model::Database`)

Handles all database operations:

```perl
sub create_message {
    my ($self, $params) = @_;

    # 1. Find or create conversation
    # 2. Insert message
    # 3. Update conversation timestamp
    # 4. Return message ID
}

sub find_or_create_conversation {
    my ($self, $from, $to) = @_;

    # Uses PostgreSQL function for consistency
    # Handles participant normalization
    # Returns conversation ID
}
```

#### Mock Providers Model (`MessagingService::Model::MockProviders`)

Simulates external messaging providers:

```perl
sub send_sms {
    my ($self, $message_data) = @_;

    # 1. Simulate random failures (10% error rate)
    # 2. Generate provider ID
    # 3. Return success/failure response
}
```

## Data Architecture

### Database Schema

```sql
-- Conversations: Groups of participants
CREATE TABLE conversations (
    id SERIAL PRIMARY KEY,
    participants TEXT[] NOT NULL,           -- Normalized array of addresses
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Messages: Individual message records
CREATE TABLE messages (
    id SERIAL PRIMARY KEY,
    conversation_id INTEGER REFERENCES conversations(id),
    message_type VARCHAR(20) NOT NULL,     -- 'sms', 'mms', 'email'
    direction VARCHAR(10) NOT NULL,        -- 'inbound', 'outbound'
    from_address TEXT NOT NULL,
    to_address TEXT NOT NULL,
    body TEXT,
    attachments JSONB DEFAULT '[]',        -- Array of URLs
    provider_id TEXT,                      -- External provider message ID
    timestamp TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Conversation Grouping Algorithm

```sql
-- PostgreSQL function for conversation management
CREATE OR REPLACE FUNCTION find_or_create_conversation(p_from TEXT, p_to TEXT)
RETURNS INTEGER AS $$
DECLARE
    conversation_id INTEGER;
    participants_array TEXT[];
BEGIN
    -- Normalize participants (sorted for consistency)
    participants_array := ARRAY[LEAST(p_from, p_to), GREATEST(p_from, p_to)];

    -- Find existing conversation
    SELECT id INTO conversation_id
    FROM conversations
    WHERE participants = participants_array;

    -- Create if not found
    IF conversation_id IS NULL THEN
        INSERT INTO conversations (participants)
        VALUES (participants_array)
        RETURNING id INTO conversation_id;
    END IF;

    RETURN conversation_id;
END;
$$ LANGUAGE plpgsql;
```

### Indexing Strategy

```sql
-- Optimized indexes for common queries
CREATE INDEX idx_conversations_participants ON conversations USING GIN (participants);
CREATE INDEX idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX idx_messages_timestamp ON messages(timestamp);
CREATE INDEX idx_messages_provider_id ON messages(provider_id);
CREATE INDEX idx_messages_from_to ON messages(from_address, to_address);
```

## Message Flow

### Outbound Message Flow

```
1. Client Request
   ↓
2. API Validation
   ↓
3. Provider Call (Mock)
   ↓
4. Database Storage
   ↓
5. Response to Client
```

**Detailed Steps**:

1. **Client Request**: HTTP POST with message data
2. **Validation**: Required fields, format validation
3. **Provider Call**: Mock provider simulates sending
4. **Database Storage**:
   - Find/create conversation
   - Insert message record
   - Update conversation timestamp
5. **Response**: Return message ID and provider ID

### Inbound Message Flow (Webhooks)

```
1. Provider Webhook
   ↓
2. Webhook Validation
   ↓
3. Database Storage
   ↓
4. Acknowledgment
```

**Detailed Steps**:

1. **Provider Webhook**: External provider sends message data
2. **Validation**: Required fields, provider-specific format
3. **Database Storage**: Same as outbound flow
4. **Acknowledgment**: HTTP 200 response

### Conversation Retrieval Flow

```
1. Client Request
   ↓
2. Database Query
   ↓
3. Data Formatting
   ↓
4. Paginated Response
```

## Error Handling Strategy

### Provider Error Simulation

```perl
# Configurable error rates
my %ERROR_RATES = (
    sms   => { server_error => 0.10, rate_limit => 0.05 },
    mms   => { server_error => 0.10, rate_limit => 0.05 },
    email => { server_error => 0.08, rate_limit => 0.03 },
);

sub simulate_provider_error {
    my ($provider_type) = @_;

    if (rand() < $ERROR_RATES{$provider_type}{server_error}) {
        return { success => 0, error => 'Provider server error', status_code => 500 };
    }

    if (rand() < $ERROR_RATES{$provider_type}{rate_limit}) {
        return { success => 0, error => 'Rate limit exceeded', status_code => 429 };
    }

    return { success => 1 };
}
```

### Error Recovery

- **Transient Errors**: Clients should retry with exponential backoff
- **Validation Errors**: Return detailed error messages
- **Provider Errors**: Propagate realistic error codes
- **Database Errors**: Graceful degradation and logging

## Security Architecture

### Input Validation

```perl
# Phone number validation
unless ($phone =~ /^\+?[1-9]\d{1,14}$/) {
    return { error => 'Invalid phone number format' };
}

# Email validation
unless ($email =~ /\@/) {
    return { error => 'Invalid email format' };
}

# JSON validation
unless ($data && ref $data eq 'HASH') {
    return { error => 'Invalid JSON data' };
}
```

### SQL Injection Prevention

- Use prepared statements for all database queries
- Parameterized queries with DBI placeholders
- No dynamic SQL construction

```perl
my $sth = $dbh->prepare('SELECT * FROM messages WHERE id = ?');
$sth->execute($message_id);
```

## Scalability Considerations

### Horizontal Scaling

```yaml
# Docker Compose scaling
version: '3.8'
services:
  messaging-service:
    deploy:
      replicas: 3

  nginx:
    image: nginx
    # Load balancer configuration
```

### Database Scaling

- **Read Replicas**: Scale read-heavy operations
- **Connection Pooling**: Efficient database connections
- **Table Partitioning**: Partition messages by date
- **Indexes**: Optimize for common query patterns

### Performance Optimization

```perl
# Connection pooling
my $pool = DBI->connect_cached($dsn, $user, $pass, {
    RaiseError => 1,
    AutoCommit => 1,
    pg_enable_utf8 => 1,
});

# Batch operations
my $sth = $dbh->prepare_cached('INSERT INTO messages ...');
foreach my $message (@messages) {
    $sth->execute(@{$message});
}
```

## Monitoring & Observability

### Health Checks

```perl
# Application health endpoint
get '/health' => sub ($c) {
    my $db_status = eval { $c->db->dbh->ping } ? 'ok' : 'error';

    $c->render(json => {
        status => $db_status eq 'ok' ? 'ok' : 'error',
        timestamp => time(),
        database => $db_status,
    });
};
```

### Logging Strategy

```perl
# Structured logging with context
$c->app->log->info("Message sent", {
    message_id => $message_id,
    provider_id => $provider_id,
    type => $message_type,
    from => $from_address,
    to => $to_address,
});

$c->app->log->error("Provider error", {
    provider => $provider_type,
    error => $error_message,
    status_code => $status_code,
});
```

### Metrics Collection

Key metrics to monitor:
- **Request Rate**: Messages per second
- **Error Rate**: Provider failures
- **Response Time**: API latency
- **Database Performance**: Query times
- **Conversation Growth**: Active conversations

## Technology Stack

### Core Technologies

- **Language**: Perl 5.34+
- **Web Framework**: Mojolicious::Lite
- **Database**: PostgreSQL 15
- **Container**: Docker + Docker Compose
- **Build System**: Make

### Perl Dependencies

```perl
# Web framework
requires 'Mojolicious', '9.0';

# Database
requires 'DBI', '1.643';
requires 'DBD::Pg', '3.0';

# JSON handling
requires 'JSON::XS', '4.0';

# Error handling
requires 'Try::Tiny', '0.30';

# Date/time
requires 'DateTime', '1.54';
requires 'DateTime::Format::ISO8601', '0.08';

# HTTP client
requires 'LWP::UserAgent', '6.0';

# UUID generation
requires 'UUID::Tiny', '1.04';
```

## Design Patterns

### MVC Pattern

- **Model**: Database and business logic
- **View**: JSON responses (no HTML templates)
- **Controller**: HTTP request handling

### Dependency Injection

```perl
# Inject dependencies through helpers
app->helper(db => sub { $database });
app->helper(messages_controller => sub { $messages_controller });
```

### Error Handling Pattern

```perl
use Try::Tiny;

try {
    # Risky operation
} catch {
    $c->app->log->error("Operation failed: $_");
    $c->render(json => {error => 'Internal server error'}, status => 500);
};
```

### Repository Pattern

Database operations are centralized in the Database model:

```perl
# Controller uses repository
my $message_id = $self->{db}->create_message($params);

# Repository handles all database logic
sub create_message {
    my ($self, $params) = @_;
    # Database operations here
}
```

This architecture provides a solid foundation for a production messaging service with clear separation of concerns, scalability considerations, and maintainable code structure.