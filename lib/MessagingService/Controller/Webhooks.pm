package MessagingService::Controller::Webhooks;

use strict;
use warnings;
use Try::Tiny;
use DateTime;

sub new {
    my ($class, $db) = @_;
    my $self = {
        db => $db,
    };
    bless $self, $class;
    return $self;
}

sub receive_sms {
    my ($self, $c) = @_;

    try {
        my $webhook_data = $c->req->json;

        # Validate required fields
        unless ($webhook_data && ref $webhook_data eq 'HASH') {
            return $c->render(json => {error => 'Invalid JSON data'}, status => 400);
        }

        my @required_fields = qw(from to type messaging_provider_id body timestamp);
        for my $field (@required_fields) {
            unless (defined $webhook_data->{$field}) {
                return $c->render(json => {error => "Missing required field: $field"}, status => 400);
            }
        }

        # Validate message type
        unless ($webhook_data->{type} =~ /^(sms|mms)$/) {
            return $c->render(json => {error => 'Invalid message type. Must be sms or mms'}, status => 400);
        }

        # Validate phone number format (basic validation)
        for my $field (qw(from to)) {
            unless ($webhook_data->{$field} =~ /^\+?[1-9]\d{1,14}$/) {
                return $c->render(json => {error => "Invalid phone number format: $field"}, status => 400);
            }
        }

        # Store message in database
        my $message_id = $self->{db}->create_message({
            message_type => $webhook_data->{type},
            direction => 'inbound',
            from_address => $webhook_data->{from},
            to_address => $webhook_data->{to},
            body => $webhook_data->{body},
            attachments => $webhook_data->{attachments} || [],
            provider_id => $webhook_data->{messaging_provider_id},
            timestamp => $webhook_data->{timestamp},
        });

        # Return success response
        $c->render(json => {
            id => $message_id,
            status => 'received',
            message => 'SMS/MMS webhook processed successfully'
        }, status => 200);

    } catch {
        $c->app->log->error("Error processing SMS webhook: $_");
        $c->render(json => {error => 'Internal server error'}, status => 500);
    };
}

sub receive_email {
    my ($self, $c) = @_;

    try {
        my $webhook_data = $c->req->json;

        # Validate required fields
        unless ($webhook_data && ref $webhook_data eq 'HASH') {
            return $c->render(json => {error => 'Invalid JSON data'}, status => 400);
        }

        my @required_fields = qw(from to xillio_id body timestamp);
        for my $field (@required_fields) {
            unless (defined $webhook_data->{$field}) {
                return $c->render(json => {error => "Missing required field: $field"}, status => 400);
            }
        }

        # Validate email format (basic validation)
        for my $field (qw(from to)) {
            unless ($webhook_data->{$field} =~ /\@/) {
                return $c->render(json => {error => "Invalid email format: $field"}, status => 400);
            }
        }

        # Store message in database
        my $message_id = $self->{db}->create_message({
            message_type => 'email',
            direction => 'inbound',
            from_address => $webhook_data->{from},
            to_address => $webhook_data->{to},
            body => $webhook_data->{body},
            attachments => $webhook_data->{attachments} || [],
            provider_id => $webhook_data->{xillio_id},
            timestamp => $webhook_data->{timestamp},
        });

        # Return success response
        $c->render(json => {
            id => $message_id,
            status => 'received',
            message => 'Email webhook processed successfully'
        }, status => 200);

    } catch {
        $c->app->log->error("Error processing email webhook: $_");
        $c->render(json => {error => 'Internal server error'}, status => 500);
    };
}

1;