package MessagingService::Controller::Messages;

use strict;
use warnings;
use Try::Tiny;
use DateTime;
use MessagingService::Model::MockProviders;

sub new {
    my ($class, $db) = @_;
    my $self = {
        db => $db,
        providers => MessagingService::Model::MockProviders->new(),
    };
    bless $self, $class;
    return $self;
}

sub send_sms {
    my ($self, $c) = @_;

    try {
        my $request_data = $c->req->json;

        # Validate required fields
        unless ($request_data && ref $request_data eq 'HASH') {
            return $c->render(json => {error => 'Invalid JSON data'}, status => 400);
        }

        my @required_fields = qw(from to type body);
        for my $field (@required_fields) {
            unless (defined $request_data->{$field}) {
                return $c->render(json => {error => "Missing required field: $field"}, status => 400);
            }
        }

        # Validate message type
        unless ($request_data->{type} =~ /^(sms|mms)$/) {
            return $c->render(json => {error => 'Invalid message type. Must be sms or mms'}, status => 400);
        }

        # Validate phone number format (basic validation)
        for my $field (qw(from to)) {
            unless ($request_data->{$field} =~ /^\+?[1-9]\d{1,14}$/) {
                return $c->render(json => {error => "Invalid phone number format: $field"}, status => 400);
            }
        }

        # Send through appropriate provider
        my $provider_response;
        if ($request_data->{type} eq 'sms') {
            $provider_response = $self->{providers}->send_sms($request_data);
        } else {
            $provider_response = $self->{providers}->send_mms($request_data);
        }

        # Handle provider errors
        unless ($provider_response->{success}) {
            return $c->render(
                json => {error => $provider_response->{error}},
                status => $provider_response->{status_code}
            );
        }

        # Store message in database
        my $message_id = $self->{db}->create_message({
            message_type => $request_data->{type},
            direction => 'outbound',
            from_address => $request_data->{from},
            to_address => $request_data->{to},
            body => $request_data->{body},
            attachments => $request_data->{attachments} || [],
            provider_id => $provider_response->{provider_id},
            timestamp => $request_data->{timestamp},
        });

        # Return success response
        $c->render(json => {
            id => $message_id,
            provider_id => $provider_response->{provider_id},
            status => $provider_response->{status},
            message => 'Message sent successfully'
        }, status => 200);

    } catch {
        $c->app->log->error("Error sending SMS: $_");
        $c->render(json => {error => 'Internal server error'}, status => 500);
    };
}

sub send_email {
    my ($self, $c) = @_;

    try {
        my $request_data = $c->req->json;

        # Validate required fields
        unless ($request_data && ref $request_data eq 'HASH') {
            return $c->render(json => {error => 'Invalid JSON data'}, status => 400);
        }

        my @required_fields = qw(from to body);
        for my $field (@required_fields) {
            unless (defined $request_data->{$field}) {
                return $c->render(json => {error => "Missing required field: $field"}, status => 400);
            }
        }

        # Validate email format (basic validation)
        for my $field (qw(from to)) {
            unless ($request_data->{$field} =~ /\@/) {
                return $c->render(json => {error => "Invalid email format: $field"}, status => 400);
            }
        }

        # Send through email provider
        my $provider_response = $self->{providers}->send_email($request_data);

        # Handle provider errors
        unless ($provider_response->{success}) {
            return $c->render(
                json => {error => $provider_response->{error}},
                status => $provider_response->{status_code}
            );
        }

        # Store message in database
        my $message_id = $self->{db}->create_message({
            message_type => 'email',
            direction => 'outbound',
            from_address => $request_data->{from},
            to_address => $request_data->{to},
            body => $request_data->{body},
            attachments => $request_data->{attachments} || [],
            provider_id => $provider_response->{provider_id},
            timestamp => $request_data->{timestamp},
        });

        # Return success response
        $c->render(json => {
            id => $message_id,
            provider_id => $provider_response->{provider_id},
            status => $provider_response->{status},
            message => 'Email sent successfully'
        }, status => 200);

    } catch {
        $c->app->log->error("Error sending email: $_");
        $c->render(json => {error => 'Internal server error'}, status => 500);
    };
}

1;