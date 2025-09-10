use Mojo::Base -strict;

use Test::More;
use Test::Mojo;
use Mojo::JSON qw(decode_json);

my $t = Test::Mojo->new('InertiaTest');

# Test plugin loading
ok $t->app->renderer->get_helper('inertia'), 'inertia helper loaded';
ok $t->app->renderer->get_helper('inertia_share'), 'inertia_share helper loaded';
ok $t->app->renderer->get_helper('inertia_location'), 'inertia_location helper loaded';

# Test regular (non-Inertia) request
$t->get_ok('/')->status_is(200)
  ->header_isnt('X-Inertia', 'true')
  ->content_like(qr/<!DOCTYPE html/)
  ->content_like(qr/data-page/)
  ->content_like(qr/InertiaTest/);

# Test Inertia request
$t->get_ok('/' => {'X-Inertia' => 'true'})->status_is(200)
  ->header_is('Content-Type', 'application/json;charset=UTF-8')
  ->json_has('/component')
  ->json_has('/props')
  ->json_has('/url')
  ->json_has('/version')
  ->json_is('/component', 'Home')
  ->json_is('/url', '/');

# Test Inertia request with version
my $version = $t->app->inertia_version;
$t->get_ok('/' => {'X-Inertia' => 'true', 'X-Inertia-Version' => $version})
  ->status_is(200)
  ->json_is('/version', $version);

# Test version mismatch (should return 409)
$t->get_ok('/' => {'X-Inertia' => 'true', 'X-Inertia-Version' => 'old-version'})
  ->status_is(409)
  ->header_exists('X-Inertia-Location');

# Test shared data
$t->get_ok('/' => {'X-Inertia' => 'true'})->status_is(200)
  ->json_has('/props/auth')
  ->json_has('/props/flash');

# Test Users page with Inertia
$t->get_ok('/users' => {'X-Inertia' => 'true'})->status_is(200)
  ->json_is('/component', 'Users/Index')
  ->json_has('/props/users')
  ->json_has('/props/can');

# Test individual user with Inertia
$t->get_ok('/users/1' => {'X-Inertia' => 'true'})->status_is(200)
  ->json_is('/component', 'Users/Show')
  ->json_has('/props/user')
  ->json_like('/props/user/name', qr/\w+/)
  ->json_like('/props/user/email', qr/@/);

# Test form submission
$t->post_ok('/forms/contact' => form => {
    name => 'Test User',
    email => 'test@example.com',
    subject => 'Test Subject',
    message => 'This is a test message for the contact form.'
  })->status_is(302)
  ->header_like('Location', qr/forms/);

# Test form validation errors with Inertia
$t->post_ok('/forms/contact' => {'X-Inertia' => 'true'} => form => {
    name => '',  # Invalid: empty name
    email => 'invalid',  # Invalid: no @
    subject => '',  # Invalid: empty subject
    message => 'hi'  # Invalid: too short
  })->status_is(200)
  ->json_is('/component', 'Forms')
  ->json_has('/props/errors');

# Test user creation with validation
$t->post_ok('/users' => {'X-Inertia' => 'true'} => form => {
    name => '',  # Invalid
    email => 'invalid'  # Invalid
  })->status_is(200)
  ->json_is('/component', 'Users/Create')
  ->json_has('/props/errors/name')
  ->json_has('/props/errors/email');

# Test successful user creation
$t->post_ok('/users' => form => {
    name => 'Test User',
    email => 'testuser@example.com',
    bio => 'This is a test user'
  })->status_is(302)
  ->header_like('Location', qr/users\/\d+/);

# Test user update
$t->put_ok('/users/1' => form => {
    name => 'Updated User',
    email => 'updated@example.com',
    bio => 'Updated biography'
  })->status_is(302);

# Test partial data request (if component has partial reload support)
$t->get_ok('/users' => {
    'X-Inertia' => 'true',
    'X-Inertia-Partial-Data' => 'users',
    'X-Inertia-Partial-Component' => 'Users/Index'
  })->status_is(200)
  ->json_has('/props/users')
  ->json_hasnt('/props/can'); # Should not include non-requested props

# Test Vary header is set for caching
$t->get_ok('/' => {'X-Inertia' => 'true'})->status_is(200)
  ->header_like('Vary', qr/X-Inertia/);

# Test that regular requests don't get JSON
$t->get_ok('/users')->status_is(200)
  ->content_unlike(qr/application\/json/)
  ->content_like(qr/<!DOCTYPE html/);

done_testing();