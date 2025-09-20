package MessagingService::Model::MockProviders;

use strict;
use warnings;
use Try::Tiny;
use UUID::Tiny ':std';
use JSON::XS;

sub new {
    my ($class) = @_;
    my $self = {};
    bless $self, $class;
    return $self;
}

sub send_sms {
    my ($self, $message_data) = @_;

    # Simulate random provider errors
    if (rand() < 0.1) {  # 10% chance of server error
        return {
            success => 0,
            error => 'Provider server error',
            status_code => 500
        };
    }

    if (rand() < 0.05) {  # 5% chance of rate limit
        return {
            success => 0,
            error => 'Rate limit exceeded',
            status_code => 429
        };
    }

    # Simulate successful send
    my $provider_id = 'sms_' . create_uuid_as_string(UUID_V4);

    return {
        success => 1,
        provider_id => $provider_id,
        status => 'sent',
        status_code => 200
    };
}

sub send_mms {
    my ($self, $message_data) = @_;

    # Simulate random provider errors
    if (rand() < 0.1) {  # 10% chance of server error
        return {
            success => 0,
            error => 'Provider server error',
            status_code => 500
        };
    }

    if (rand() < 0.05) {  # 5% chance of rate limit
        return {
            success => 0,
            error => 'Rate limit exceeded',
            status_code => 429
        };
    }

    # Validate attachments for MMS
    my $attachments = $message_data->{attachments} || [];
    if (@$attachments == 0) {
        return {
            success => 0,
            error => 'MMS requires at least one attachment',
            status_code => 400
        };
    }

    # Simulate successful send
    my $provider_id = 'mms_' . create_uuid_as_string(UUID_V4);

    return {
        success => 1,
        provider_id => $provider_id,
        status => 'sent',
        status_code => 200
    };
}

sub send_email {
    my ($self, $message_data) = @_;

    # Simulate random provider errors
    if (rand() < 0.08) {  # 8% chance of server error
        return {
            success => 0,
            error => 'Email provider server error',
            status_code => 500
        };
    }

    if (rand() < 0.03) {  # 3% chance of rate limit
        return {
            success => 0,
            error => 'Email rate limit exceeded',
            status_code => 429
        };
    }

    # Validate email addresses
    my $from = $message_data->{from};
    my $to = $message_data->{to};

    unless ($from =~ /\@/ && $to =~ /\@/) {
        return {
            success => 0,
            error => 'Invalid email address format',
            status_code => 400
        };
    }

    # Simulate successful send
    my $provider_id = 'email_' . create_uuid_as_string(UUID_V4);

    return {
        success => 1,
        provider_id => $provider_id,
        status => 'sent',
        status_code => 200
    };
}

1;