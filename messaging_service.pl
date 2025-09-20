#!/usr/bin/env perl

use strict;
use warnings;
use FindBin qw($Bin);
use lib "$Bin/lib";

use Mojolicious::Lite -signatures;
use MessagingService::Model::Database;
use MessagingService::Controller::Messages;
use MessagingService::Controller::Conversations;
use MessagingService::Controller::Webhooks;

# Configuration - use environment variables for Docker compatibility
my $db_host = $ENV{DB_HOST} || 'localhost';
my $db_port = $ENV{DB_PORT} || '5432';
my $db_name = $ENV{DB_NAME} || 'messaging_service';
my $db_user = $ENV{DB_USER} || 'messaging_user';
my $db_password = $ENV{DB_PASSWORD} || 'messaging_password';

app->config(
    database => {
        dsn      => "dbi:Pg:dbname=$db_name;host=$db_host;port=$db_port",
        username => $db_user,
        password => $db_password,
        options  => {
            RaiseError => 1,
            AutoCommit => 1,
            pg_enable_utf8 => 1,
        }
    }
);

# Initialize database connection
app->helper(db => sub {
    state $db = MessagingService::Model::Database->new(app->config->{database});
    return $db;
});

# Initialize controllers
app->helper(messages_controller => sub {
    state $controller = MessagingService::Controller::Messages->new(app->db);
    return $controller;
});

app->helper(conversations_controller => sub {
    state $controller = MessagingService::Controller::Conversations->new(app->db);
    return $controller;
});

app->helper(webhooks_controller => sub {
    state $controller = MessagingService::Controller::Webhooks->new(app->db);
    return $controller;
});

# Enable CORS for all routes
hook before_render => sub ($c, $args) {
    $c->res->headers->header('Access-Control-Allow-Origin' => '*');
    $c->res->headers->header('Access-Control-Allow-Methods' => 'GET, POST, PUT, DELETE, OPTIONS');
    $c->res->headers->header('Access-Control-Allow-Headers' => 'Content-Type, Authorization');
};

# Handle preflight OPTIONS requests
options '*' => sub ($c) {
    $c->render(text => '', status => 204);
};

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

post '/api/webhooks/email' => sub ($c) {
    $c->webhooks_controller->receive_email($c);
};

# Conversation endpoints
get '/api/conversations' => sub ($c) {
    $c->conversations_controller->list_conversations($c);
};

get '/api/conversations/:id/messages' => sub ($c) {
    $c->conversations_controller->get_messages($c);
};

# Health check endpoint
get '/health' => sub ($c) {
    $c->render(json => { status => 'ok', timestamp => time() });
};

# Start the application
app->start;