use Mojo::Base -strict;

use Test::More;
use Test::Mojo;

my $t = Test::Mojo->new('InertiaTest');

# Test basic application functionality
$t->get_ok('/')->status_is(200)->content_like(qr/InertiaTest/);

# Test About page
$t->get_ok('/about')->status_is(200);

# Test Forms page
$t->get_ok('/forms')->status_is(200);

# Test Users index
$t->get_ok('/users')->status_is(200);

# Test Users show
$t->get_ok('/users/1')->status_is(200);

# Test Users create page
$t->get_ok('/users/create')->status_is(200);

# Test Users edit page
$t->get_ok('/users/1/edit')->status_is(200);

# Test API endpoints
$t->get_ok('/api/users')->status_is(200)->json_has('/users')->json_has('/total');

$t->get_ok('/api/users/1')->status_is(200)->json_has('/user');

# Test non-existent user
$t->get_ok('/api/users/999')->status_is(404)->json_is('/error', 'User not found');

done_testing();