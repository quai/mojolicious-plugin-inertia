package InertiaTest;
use Mojo::Base 'Mojolicious', -signatures;
use Mojo::File qw(curfile);

sub startup ($self) {
    # Load configuration from hash returned by config file
    my $config = $self->plugin('NotYAMLConfig');
    
    # Configure the application
    $self->secrets($config->{secrets});
    
    # Configure Inertia plugin
    $self->plugin('Inertia' => {
        version => sub ($c) {
            # Try to read version from Vite manifest, fallback to timestamp
            return $c->_read_manifest_version() || time();
        },
        shared => {
            # Shared data available to all Inertia responses
            auth => sub ($c) { 
                return {
                    user => $c->session('user')
                };
            },
            flash => sub ($c) {
                # Get flash data without consuming it first
                my $flash = $c->flash;
                # Return the flash data if it exists
                return %$flash ? $flash : undef;
            },
        },
        root_view => 'inertia/app',
        manifest_path => 'public/dist/.vite/manifest.json',
    });
    
    # Configure session
    $self->sessions->default_expiration(86400); # 24 hours
    
    # Set up static file serving
    $self->static->paths(['public']);
    
    # Router
    my $r = $self->routes;
    
    # Enable CSRF protection
    $r->namespaces(['InertiaTest::Controller']);
    
    # Home page
    $r->get('/')->to('example#home')->name('home');
    
    # About page
    $r->get('/about')->to('example#about')->name('about');
    
    # Users resource routes
    $r->get('/users')->to('users#index')->name('users');
    $r->get('/users/:id' => [id => qr/\d+/])->to('users#show')->name('user');
    $r->get('/users/create')->to('users#create')->name('create_user');
    $r->post('/users')->to('users#store')->name('store_user');
    $r->get('/users/:id/edit' => [id => qr/\d+/])->to('users#edit')->name('edit_user');
    $r->put('/users/:id' => [id => qr/\d+/])->to('users#update')->name('update_user');
    $r->delete('/users/:id' => [id => qr/\d+/])->to('users#destroy')->name('destroy_user');
    
    # API routes for testing
    my $api = $r->under('/api');
    $api->get('/users')->to('users#api_index');
    $api->get('/users/:id' => [id => qr/\d+/])->to('users#api_show');
    
    # Form example routes
    $r->get('/forms')->to('example#forms')->name('forms');
    $r->post('/forms/contact')->to('example#contact')->name('contact');
    
    # Session test routes
    $r->get('/login')->to('example#login_form')->name('login_form');
    $r->post('/login')->to('example#login')->name('login');
    $r->post('/logout')->to('example#logout')->name('logout');
}

1;