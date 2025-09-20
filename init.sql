-- Database initialization script for messaging service

-- Create conversations table
CREATE TABLE IF NOT EXISTS conversations (
    id SERIAL PRIMARY KEY,
    participants TEXT[] NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index on participants for efficient conversation lookup
CREATE INDEX IF NOT EXISTS idx_conversations_participants ON conversations USING GIN (participants);

-- Create messages table
CREATE TABLE IF NOT EXISTS messages (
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

-- Create indexes for efficient querying
CREATE INDEX IF NOT EXISTS idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX IF NOT EXISTS idx_messages_timestamp ON messages(timestamp);
CREATE INDEX IF NOT EXISTS idx_messages_provider_id ON messages(provider_id);
CREATE INDEX IF NOT EXISTS idx_messages_from_to ON messages(from_address, to_address);

-- Function to update conversation updated_at timestamp
CREATE OR REPLACE FUNCTION update_conversation_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE conversations
    SET updated_at = NOW()
    WHERE id = NEW.conversation_id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to automatically update conversation timestamp when message is added
CREATE TRIGGER trigger_update_conversation_timestamp
    AFTER INSERT ON messages
    FOR EACH ROW
    EXECUTE FUNCTION update_conversation_timestamp();

-- Function to find or create conversation based on participants
CREATE OR REPLACE FUNCTION find_or_create_conversation(p_from TEXT, p_to TEXT)
RETURNS INTEGER AS $$
DECLARE
    conversation_id INTEGER;
    participants_array TEXT[];
BEGIN
    -- Normalize participants array (sorted to ensure consistency)
    participants_array := ARRAY[LEAST(p_from, p_to), GREATEST(p_from, p_to)];

    -- Try to find existing conversation
    SELECT id INTO conversation_id
    FROM conversations
    WHERE participants = participants_array;

    -- If not found, create new conversation
    IF conversation_id IS NULL THEN
        INSERT INTO conversations (participants)
        VALUES (participants_array)
        RETURNING id INTO conversation_id;
    END IF;

    RETURN conversation_id;
END;
$$ LANGUAGE plpgsql;