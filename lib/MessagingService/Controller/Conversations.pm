package MessagingService::Controller::Conversations;

use strict;
use warnings;
use Try::Tiny;

sub new {
    my ($class, $db) = @_;
    my $self = {
        db => $db,
    };
    bless $self, $class;
    return $self;
}

sub list_conversations {
    my ($self, $c) = @_;

    try {
        # Get query parameters for pagination
        my $limit = $c->param('limit') || 50;
        my $offset = $c->param('offset') || 0;

        # Validate pagination parameters
        $limit = int($limit);
        $offset = int($offset);

        if ($limit < 1 || $limit > 100) {
            $limit = 50;
        }

        if ($offset < 0) {
            $offset = 0;
        }

        # Get conversations from database
        my $conversations = $self->{db}->get_conversations($limit, $offset);

        # Format response
        my @formatted_conversations;
        for my $conversation (@$conversations) {
            push @formatted_conversations, {
                id => $conversation->{id},
                participants => $conversation->{participants},
                message_count => $conversation->{message_count},
                created_at => $conversation->{created_at},
                updated_at => $conversation->{updated_at},
                last_message_at => $conversation->{last_message_at},
            };
        }

        $c->render(json => {
            conversations => \@formatted_conversations,
            pagination => {
                limit => $limit,
                offset => $offset,
                total => scalar(@formatted_conversations)
            }
        }, status => 200);

    } catch {
        $c->app->log->error("Error listing conversations: $_");
        $c->render(json => {error => 'Internal server error'}, status => 500);
    };
}

sub get_messages {
    my ($self, $c) = @_;

    try {
        my $conversation_id = $c->param('id');

        # Validate conversation ID
        unless ($conversation_id && $conversation_id =~ /^\d+$/) {
            return $c->render(json => {error => 'Invalid conversation ID'}, status => 400);
        }

        # Check if conversation exists
        unless ($self->{db}->conversation_exists($conversation_id)) {
            return $c->render(json => {error => 'Conversation not found'}, status => 404);
        }

        # Get query parameters for pagination
        my $limit = $c->param('limit') || 50;
        my $offset = $c->param('offset') || 0;

        # Validate pagination parameters
        $limit = int($limit);
        $offset = int($offset);

        if ($limit < 1 || $limit > 100) {
            $limit = 50;
        }

        if ($offset < 0) {
            $offset = 0;
        }

        # Get messages from database
        my $messages = $self->{db}->get_conversation_messages($conversation_id, $limit, $offset);

        # Format response
        my @formatted_messages;
        for my $message (@$messages) {
            push @formatted_messages, {
                id => $message->{id},
                type => $message->{message_type},
                direction => $message->{direction},
                from => $message->{from_address},
                to => $message->{to_address},
                body => $message->{body},
                attachments => $message->{attachments},
                provider_id => $message->{provider_id},
                timestamp => $message->{timestamp},
                created_at => $message->{created_at},
            };
        }

        $c->render(json => {
            conversation_id => $conversation_id,
            messages => \@formatted_messages,
            pagination => {
                limit => $limit,
                offset => $offset,
                total => scalar(@formatted_messages)
            }
        }, status => 200);

    } catch {
        $c->app->log->error("Error getting messages: $_");
        $c->render(json => {error => 'Internal server error'}, status => 500);
    };
}

1;