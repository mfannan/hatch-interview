package MessagingService::Model::Database;

use strict;
use warnings;
use DBI;
use Try::Tiny;
use DateTime;
use DateTime::Format::ISO8601;
use JSON::XS;

sub new {
    my ($class, $config) = @_;

    my $self = {
        config => $config,
        dbh => undef,
    };

    bless $self, $class;
    $self->_connect();
    return $self;
}

sub _connect {
    my ($self) = @_;

    my $config = $self->{config};
    $self->{dbh} = DBI->connect(
        $config->{dsn},
        $config->{username},
        $config->{password},
        $config->{options}
    ) or die "Cannot connect to database: $DBI::errstr";
}

sub dbh {
    my ($self) = @_;

    # Check if connection is still alive
    unless ($self->{dbh} && $self->{dbh}->ping) {
        $self->_connect();
    }

    return $self->{dbh};
}

sub find_or_create_conversation {
    my ($self, $from, $to) = @_;

    my $dbh = $self->dbh;
    my $sth = $dbh->prepare('SELECT find_or_create_conversation(?, ?)');
    $sth->execute($from, $to);

    my ($conversation_id) = $sth->fetchrow_array();
    return $conversation_id;
}

sub create_message {
    my ($self, $params) = @_;

    my $dbh = $self->dbh;

    # Find or create conversation
    my $conversation_id = $self->find_or_create_conversation(
        $params->{from_address},
        $params->{to_address}
    );

    # Parse timestamp
    my $timestamp = $params->{timestamp};
    if ($timestamp && !ref $timestamp) {
        try {
            $timestamp = DateTime::Format::ISO8601->parse_datetime($timestamp);
        } catch {
            $timestamp = DateTime->now(time_zone => 'UTC');
        };
    } else {
        $timestamp = DateTime->now(time_zone => 'UTC');
    }

    # Encode attachments as JSON
    my $attachments = $params->{attachments} || [];
    my $attachments_json = encode_json($attachments);

    my $sth = $dbh->prepare(q{
        INSERT INTO messages (
            conversation_id, message_type, direction, from_address, to_address,
            body, attachments, provider_id, timestamp
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        RETURNING id
    });

    $sth->execute(
        $conversation_id,
        $params->{message_type},
        $params->{direction},
        $params->{from_address},
        $params->{to_address},
        $params->{body},
        $attachments_json,
        $params->{provider_id},
        $timestamp->strftime('%Y-%m-%d %H:%M:%S%z')
    );

    my ($message_id) = $sth->fetchrow_array();
    return $message_id;
}

sub get_conversations {
    my ($self, $limit, $offset) = @_;

    $limit //= 50;
    $offset //= 0;

    my $dbh = $self->dbh;
    my $sth = $dbh->prepare(q{
        SELECT
            c.id,
            c.participants,
            c.created_at,
            c.updated_at,
            COUNT(m.id) as message_count,
            MAX(m.timestamp) as last_message_at
        FROM conversations c
        LEFT JOIN messages m ON c.id = m.conversation_id
        GROUP BY c.id, c.participants, c.created_at, c.updated_at
        ORDER BY COALESCE(MAX(m.timestamp), c.created_at) DESC
        LIMIT ? OFFSET ?
    });

    $sth->execute($limit, $offset);

    my @conversations;
    while (my $row = $sth->fetchrow_hashref) {
        # Parse participants array
        my $participants_str = $row->{participants};
        $participants_str =~ s/^{|}$//g;  # Remove braces
        my @participants = split /,/, $participants_str;
        $row->{participants} = \@participants;

        push @conversations, $row;
    }

    return \@conversations;
}

sub get_conversation_messages {
    my ($self, $conversation_id, $limit, $offset) = @_;

    $limit //= 50;
    $offset //= 0;

    my $dbh = $self->dbh;
    my $sth = $dbh->prepare(q{
        SELECT
            id, message_type, direction, from_address, to_address,
            body, attachments, provider_id, timestamp, created_at
        FROM messages
        WHERE conversation_id = ?
        ORDER BY timestamp ASC
        LIMIT ? OFFSET ?
    });

    $sth->execute($conversation_id, $limit, $offset);

    my @messages;
    while (my $row = $sth->fetchrow_hashref) {
        # Decode attachments JSON
        if ($row->{attachments}) {
            try {
                $row->{attachments} = decode_json($row->{attachments});
            } catch {
                $row->{attachments} = [];
            };
        } else {
            $row->{attachments} = [];
        }

        push @messages, $row;
    }

    return \@messages;
}

sub conversation_exists {
    my ($self, $conversation_id) = @_;

    my $dbh = $self->dbh;
    my $sth = $dbh->prepare('SELECT id FROM conversations WHERE id = ?');
    $sth->execute($conversation_id);

    return $sth->fetchrow_array() ? 1 : 0;
}

1;