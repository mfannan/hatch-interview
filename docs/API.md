# API Documentation

## Overview

The Messaging Service provides a unified REST API for sending and receiving messages across multiple providers (SMS, MMS, Email). The service automatically groups messages into conversations based on participants.

**Base URL:** `http://localhost:8080`

## Authentication

Currently, no authentication is required for this demo service.

## Error Handling

The API returns standard HTTP status codes:

- `200` - Success
- `400` - Bad Request (validation errors)
- `404` - Not Found
- `429` - Rate Limited (provider simulation)
- `500` - Internal Server Error (provider simulation)

Error responses follow this format:
```json
{
  "error": "Error description"
}
```

## Endpoints

### Send SMS/MMS Message

**POST** `/api/messages/sms`

Send an SMS or MMS message through the messaging provider.

#### Request Body
```json
{
  "from": "+12016661234",
  "to": "+18045551234",
  "type": "sms|mms",
  "body": "Message content",
  "attachments": ["url1", "url2"],
  "timestamp": "2024-11-01T14:00:00Z"
}
```

#### Response
```json
{
  "id": 123,
  "provider_id": "sms_uuid-here",
  "status": "sent",
  "message": "Message sent successfully"
}
```

#### Field Descriptions
- `from` (required) - Phone number in E.164 format
- `to` (required) - Phone number in E.164 format
- `type` (required) - Message type: "sms" or "mms"
- `body` (required) - Message text content
- `attachments` (optional) - Array of attachment URLs (required for MMS)
- `timestamp` (optional) - UTC timestamp, defaults to current time

---

### Send Email Message

**POST** `/api/messages/email`

Send an email message through the email provider.

#### Request Body
```json
{
  "from": "user@example.com",
  "to": "contact@example.com",
  "body": "Email content with <b>HTML</b> support",
  "attachments": ["url1", "url2"],
  "timestamp": "2024-11-01T14:00:00Z"
}
```

#### Response
```json
{
  "id": 124,
  "provider_id": "email_uuid-here",
  "status": "sent",
  "message": "Email sent successfully"
}
```

---

### SMS/MMS Webhook

**POST** `/api/webhooks/sms`

Receives incoming SMS/MMS messages from providers.

#### Request Body
```json
{
  "from": "+18045551234",
  "to": "+12016661234",
  "type": "sms|mms",
  "messaging_provider_id": "provider-message-id",
  "body": "Incoming message text",
  "attachments": ["url1"],
  "timestamp": "2024-11-01T14:00:00Z"
}
```

#### Response
```json
{
  "id": 125,
  "status": "received",
  "message": "SMS/MMS webhook processed successfully"
}
```

---

### Email Webhook

**POST** `/api/webhooks/email`

Receives incoming email messages from providers.

#### Request Body
```json
{
  "from": "contact@example.com",
  "to": "user@example.com",
  "xillio_id": "email-provider-id",
  "body": "<html><body>Email content</body></html>",
  "attachments": ["url1"],
  "timestamp": "2024-11-01T14:00:00Z"
}
```

#### Response
```json
{
  "id": 126,
  "status": "received",
  "message": "Email webhook processed successfully"
}
```

---

### List Conversations

**GET** `/api/conversations`

Retrieves all conversations with message counts.

#### Query Parameters
- `limit` (optional) - Number of conversations to return (1-100, default: 50)
- `offset` (optional) - Number of conversations to skip (default: 0)

#### Response
```json
{
  "conversations": [
    {
      "id": 1,
      "participants": ["+12016661234", "+18045551234"],
      "message_count": 15,
      "created_at": "2024-11-01T14:00:00Z",
      "updated_at": "2024-11-01T16:30:00Z",
      "last_message_at": "2024-11-01T16:30:00Z"
    }
  ],
  "pagination": {
    "limit": 50,
    "offset": 0,
    "total": 1
  }
}
```

---

### Get Conversation Messages

**GET** `/api/conversations/{id}/messages`

Retrieves all messages for a specific conversation.

#### Path Parameters
- `id` (required) - Conversation ID

#### Query Parameters
- `limit` (optional) - Number of messages to return (1-100, default: 50)
- `offset` (optional) - Number of messages to skip (default: 0)

#### Response
```json
{
  "conversation_id": "1",
  "messages": [
    {
      "id": 123,
      "type": "sms",
      "direction": "outbound",
      "from": "+12016661234",
      "to": "+18045551234",
      "body": "Hello!",
      "attachments": [],
      "provider_id": "sms_uuid",
      "timestamp": "2024-11-01T14:00:00Z",
      "created_at": "2024-11-01T14:00:01Z"
    }
  ],
  "pagination": {
    "limit": 50,
    "offset": 0,
    "total": 1
  }
}
```

#### Message Fields
- `id` - Internal message ID
- `type` - Message type: "sms", "mms", or "email"
- `direction` - "inbound" or "outbound"
- `from` - Sender address (phone/email)
- `to` - Recipient address (phone/email)
- `body` - Message content
- `attachments` - Array of attachment URLs
- `provider_id` - Provider's message identifier
- `timestamp` - Original message timestamp
- `created_at` - When message was stored in database

---

### Health Check

**GET** `/health`

Simple health check endpoint.

#### Response
```json
{
  "status": "ok",
  "timestamp": 1699027200
}
```

## Provider Error Simulation

The mock providers simulate real-world failures:

- **SMS Provider:** 10% chance of HTTP 500, 5% chance of HTTP 429
- **MMS Provider:** 10% chance of HTTP 500, 5% chance of HTTP 429
- **Email Provider:** 8% chance of HTTP 500, 3% chance of HTTP 429

This demonstrates proper error handling as required by real messaging providers.

## Rate Limits

No rate limits are enforced by the service itself, but provider simulations may return HTTP 429 responses.

## Message Formats

### Phone Numbers
- Must be in E.164 format (e.g., +12016661234)
- Basic validation: starts with +, followed by country code and number

### Email Addresses
- Basic validation: must contain @ symbol
- Supports HTML content in body

### Timestamps
- ISO 8601 format in UTC timezone
- Example: "2024-11-01T14:00:00Z"

### Attachments
- Provided as array of URLs
- No validation of URL accessibility
- Required for MMS messages