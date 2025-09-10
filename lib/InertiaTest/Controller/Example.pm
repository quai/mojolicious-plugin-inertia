package InertiaTest::Controller::Example;
use Mojo::Base 'Mojolicious::Controller', -signatures;

sub home ($self) {
    $self->inertia('Home', {
        title => 'Welcome to InertiaTest',
        time => time(),
    });
}

sub about ($self) {
    $self->inertia('About');
}

sub forms ($self) {
    $self->inertia('Forms');
}

sub contact ($self) {
    my $validation = $self->validation;
    
    # Validate input
    $validation->required('name')->size(2, 50);
    $validation->required('email')->like(qr/\@/);
    $validation->required('subject')->size(5, 100);
    $validation->required('message')->size(10, 1000);
    
    if ($validation->has_error) {
        # Return with validation errors (handled by plugin)
        return $self->inertia('Forms');
    }
    
    # Simulate processing the contact form
    my $name = $validation->param('name');
    my $email = $validation->param('email');
    my $subject = $validation->param('subject');
    my $message = $validation->param('message');
    
    # In a real app, you would send an email, save to database, etc.
    $self->app->log->info("Contact form submitted by $name ($email): $subject");
    
    # Flash success message and redirect
    $self->flash(success => "Thank you, $name! Your message has been received.");
    $self->redirect_to('forms');
}

sub login_form ($self) {
    $self->inertia('Auth/Login');
}

sub login ($self) {
    my $validation = $self->validation;
    
    $validation->required('email')->like(qr/\@/);
    $validation->required('password')->size(6, 50);
    
    if ($validation->has_error) {
        return $self->inertia('Auth/Login');
    }
    
    my $email = $validation->param('email');
    my $password = $validation->param('password');
    
    # Simple demo authentication (don't do this in production!)
    if ($email eq 'demo@example.com' && $password eq 'password') {
        # Set session
        $self->session(user => {
            id => 1,
            email => $email,
            name => 'Demo User',
            logged_in_at => time()
        });
        
        $self->flash(success => 'Successfully logged in!');
        $self->inertia_location($self->url_for('/'));
    } else {
        $self->flash(error => 'Invalid email or password.');
        $self->inertia('Auth/Login');
    }
}

sub logout ($self) {
    # Clear session
    $self->session(expires => 1);
    $self->flash(success => 'Successfully logged out.');
    $self->inertia_location($self->url_for('/'));
}

1;