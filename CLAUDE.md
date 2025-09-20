# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a backend interview project scaffold for implementing a messaging service that provides unified communication through multiple providers (SMS, MMS, Email). The service handles both outbound messaging and inbound webhooks, with conversation management and data persistence.

## Core Architecture

**Messaging Service Design:**
- Unified API for sending messages through different providers (SMS/MMS and Email)
- Webhook endpoints for receiving inbound messages from providers
- Conversation management that automatically groups messages by participants (from/to addresses)
- PostgreSQL database for persisting conversations and messages with proper relationships

**Expected API Structure:**
- `POST /api/messages/sms` - Send SMS/MMS messages
- `POST /api/messages/email` - Send email messages
- `POST /api/webhooks/sms` - Receive SMS/MMS webhooks
- `POST /api/webhooks/email` - Receive email webhooks
- `GET /api/conversations` - List conversations
- `GET /api/conversations/{id}/messages` - Get messages for a conversation

## Development Commands

**Setup and Database:**
```bash
make setup              # Initialize project and start PostgreSQL database
make db-up              # Start PostgreSQL database only
make db-down            # Stop PostgreSQL database
make db-shell           # Connect to database shell
make db-logs            # Show database logs
```

**Development:**
```bash
make run                # Run the application via ./bin/start.sh
make test               # Run tests via ./bin/test.sh
make clean              # Clean up and stop containers
```

**Database Connection:**
```bash
docker-compose exec postgres psql -U messaging_user -d messaging_service
```

## Database Configuration

- **Database:** `messaging_service`
- **User:** `messaging_user`
- **Password:** `messaging_password`
- **Port:** `5432`
- **Engine:** PostgreSQL 15 Alpine

## Application Startup

The application is started via `./bin/start.sh`. This script is currently a placeholder that needs to be implemented with the actual application startup logic for the chosen programming language/framework.

## Testing

The `./bin/test.sh` script contains comprehensive curl-based API tests that exercise:
- Sending SMS/MMS messages
- Sending email messages
- Receiving SMS/MMS webhooks
- Receiving email webhooks
- Retrieving conversations and messages

The test script expects the application to run on `http://localhost:8080`.

## Key Implementation Notes

- All external messaging providers should be mocked - no actual third-party integrations required
- Handle provider error scenarios (HTTP 500, 429) gracefully
- Messages include provider-specific IDs (`messaging_provider_id` for SMS/MMS, `xillio_id` for email)
- Email supports HTML content, SMS/MMS are text-based
- Attachments are supported via URLs for both message types
- All timestamps should be in UTC ISO format

## Project Structure

```
├── bin/                    # Scripts and executables
│   ├── start.sh           # Application startup script (implement this)
│   └── test.sh            # API testing script with curl commands
├── docker-compose.yml      # PostgreSQL database setup
├── Makefile               # Build and development commands
└── README.md              # Project requirements and guidelines
```