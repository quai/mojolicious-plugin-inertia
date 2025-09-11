package InertiaTest::Controller::Users;
use Mojo::Base 'Mojolicious::Controller', -signatures;

# In-memory user storage for demo purposes
# In a real app, you'd use a database
my @users = (
    {
        id => 1,
        name => 'John Doe',
        email => 'john@example.com',
        bio => 'Software developer with 10 years of experience.',
        created_at => time() - 86400 * 30, # 30 days ago
        updated_at => time() - 86400 * 5,  # 5 days ago
    },
    {
        id => 2,
        name => 'Jane Smith',
        email => 'jane@example.com',
        bio => 'UX designer passionate about creating beautiful interfaces.',
        created_at => time() - 86400 * 20, # 20 days ago
        updated_at => time() - 86400 * 2,  # 2 days ago
    },
    {
        id => 3,
        name => 'Bob Johnson',
        email => 'bob@example.com',
        bio => '',
        created_at => time() - 86400 * 10, # 10 days ago
        updated_at => time() - 86400 * 10,
    },
);

my $next_id = 4;

sub index ($self) {
    # Simulate permissions
    my $can = {
        create => 1,
        edit => 1,
        delete => 1,
    };
    
    $self->inertia('Users/Index', {
        users => \@users,
        can => $can,
    });
}

sub show ($self) {
    my $id = $self->param('id');
    my $user = _find_user($id);
    
    unless ($user) {
        $self->app->log->info("Setting flash message: User not found for ID $id");
        $self->flash(error => 'User not found.');

        return $self->inertia_location($self->url_for('users'));
    }
    
    my $can = {
        edit => 1,
        delete => 1,
    };
    
    $self->inertia('Users/Show', {
        user => $user,
        can => $can,
    });
}

sub create ($self) {
    $self->inertia('Users/Create');
}

sub store ($self) {
    my $validation = $self->validation;
    
    # Validate input
    $validation->required('name')->size(2, 50);
    $validation->required('email')->like(qr/\@/);
    $validation->optional('bio')->size(0, 500);
    
    # Check for unique email
    my $email = $validation->param('email');
    if ($email && _find_user_by_email($email)) {
        $validation->error(email => ['Email already exists']);
    }
    
    if ($validation->has_error) {
        return $self->inertia('Users/Create');
    }
    
    # Create new user
    my $user = {
        id => $next_id++,
        name => $validation->param('name'),
        email => $email,
        bio => $validation->param('bio') || '',
        created_at => time(),
        updated_at => time(),
    };
    
    push @users, $user;
    
    $self->flash(success => "User '$user->{name}' created successfully!");
    $self->inertia_location($self->url_for('user', id => $user->{id}));
}

sub edit ($self) {
    my $id = $self->param('id');
    my $user = _find_user($id);
    
    unless ($user) {
        $self->flash(error => 'User not found.');
        return $self->inertia_location($self->url_for('users'));
    }
    
    $self->inertia('Users/Edit', {
        user => $user,
    });
}

sub update ($self) {
    my $id = $self->param('id');
    my $user = _find_user($id);
    
    unless ($user) {
        $self->flash(error => 'User not found.');
        return $self->inertia_location($self->url_for('users'));
    }
    
    my $validation = $self->validation;
    
    # Validate input
    $validation->required('name')->size(2, 50);
    $validation->required('email')->like(qr/\@/);
    $validation->optional('bio')->size(0, 500);
    
    # Check for unique email (excluding current user)
    my $email = $validation->param('email');
    if ($email && $email ne $user->{email}) {
        if (_find_user_by_email($email)) {
            $validation->error(email => ['Email already exists']);
        }
    }
    
    if ($validation->has_error) {
        return $self->inertia('Users/Edit', { user => $user });
    }
    
    # Update user
    $user->{name} = $validation->param('name');
    $user->{email} = $email;
    $user->{bio} = $validation->param('bio') || '';
    $user->{updated_at} = time();
    
    $self->flash(success => "User '$user->{name}' updated successfully!");
    $self->inertia_location($self->url_for('user', id => $user->{id}));
}

sub destroy ($self) {
    my $id = $self->param('id');
    my $user_index = _find_user_index($id);
    
    unless (defined $user_index) {
        $self->flash(error => 'User not found.');
        return $self->inertia_location($self->url_for('users'));
    }
    
    my $user = splice @users, $user_index, 1;
    
    $self->flash(success => "User '$user->{name}' deleted successfully!");
    $self->inertia_location($self->url_for('users'));
}

# API endpoints for testing
sub api_index ($self) {
    $self->render(json => {
        users => \@users,
        total => scalar(@users),
    });
}

sub api_show ($self) {
    my $id = $self->param('id');
    my $user = _find_user($id);
    
    unless ($user) {
        return $self->render(json => { error => 'User not found' }, status => 404);
    }
    
    $self->render(json => { user => $user });
}

# Helper functions
sub _find_user ($id) {
    return (grep { $_->{id} == $id } @users)[0];
}

sub _find_user_by_email ($email) {
    return (grep { $_->{email} eq $email } @users)[0];
}

sub _find_user_index ($id) {
    for my $i (0 .. $#users) {
        return $i if $users[$i]->{id} == $id;
    }
    return undef;
}

1;
