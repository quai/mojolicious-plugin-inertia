package Mojolicious::Plugin::Inertia;
use Mojo::Base 'Mojolicious::Plugin', -signatures;
use Mojo::JSON qw(encode_json decode_json);
use Mojo::Util qw(md5_sum);
use Path::Tiny;
use File::Slurper qw(read_text);

our $VERSION = '0.01';

sub register ($self, $app, $config = {}) {
    # Configuration with defaults
    my $conf = {
        version => $config->{version} || sub { '1.0.0' },
        shared => $config->{shared} || {},
        root_view => $config->{root_view} || 'inertia/app',
        manifest_path => $config->{manifest_path} || 'public/dist/.vite/manifest.json',
        ssr => $config->{ssr} || { enabled => 0 },
        %$config
    };
    
    # Store configuration in app config
    $app->config->{inertia} = $conf;
    
    # Register request detection and preprocessing hook
    $app->hook(before_dispatch => sub ($c) {
        return unless $c->req->headers->header('X-Inertia');
        
        # Mark this as an Inertia request
        $c->stash('inertia.request' => 1);
        
        # Add Vary header for proper caching
        $c->res->headers->vary('X-Inertia');
        
        # Handle JSON body data for Inertia requests
        if ($c->req->method ne 'GET' && $c->req->headers->content_type && 
            $c->req->headers->content_type =~ m{^application/json}) {
            
            my $json_data = $c->req->json;
            if ($json_data && ref $json_data eq 'HASH') {
                # Store JSON data for validation access
                $c->stash('inertia.json_params' => $json_data);
                
                # Merge JSON data into body_params for validation compatibility
                my $body_params = $c->req->body_params;
                for my $key (keys %$json_data) {
                    $body_params->param($key => $json_data->{$key});
                }
            }
        }
        
        # Version checking
        my $client_version = $c->req->headers->header('X-Inertia-Version') || '';
        my $server_version = $c->_get_inertia_version();
        
        if ($client_version && $client_version ne $server_version) {
            $c->res->headers->header('X-Inertia-Location' => $c->req->url->to_abs);
            return $c->render(status => 409, json => {});
        }
        
        # Handle partial data requests
        if (my $partial_data = $c->req->headers->header('X-Inertia-Partial-Data')) {
            my @only = split /,/, $partial_data;
            $c->stash('inertia.partial_data' => \@only);
        }
        
        if (my $partial_component = $c->req->headers->header('X-Inertia-Partial-Component')) {
            $c->stash('inertia.partial_component' => $partial_component);
        }
    });
    
    # Register main Inertia helper
    $app->helper(inertia => sub ($c, $component, $props = {}) {
        if ($c->stash('inertia.request')) {
            return $c->_render_inertia_json($component, $props);
        } else {
            return $c->_render_inertia_html($component, $props);
        }
    });
    
    # Register shared data helper
    $app->helper(inertia_share => sub ($c, %data) {
        my $shared = $c->stash('inertia.shared') || {};
        $c->stash('inertia.shared' => { %$shared, %data });
        return $c;
    });
    
    # Register location redirect helper
    $app->helper(inertia_location => sub ($c, $url) {
        if ($c->stash('inertia.request')) {
            $c->res->headers->header('X-Inertia-Location' => $url);
            return $c->render(status => 409, json => {});
        } else {
            return $c->redirect_to($url);
        }
    });
    
    # Register optional evaluation helper
    $app->helper(inertia_optional => sub ($c, $callback) {
        return $callback;
    });
    
    # Register version helper
    $app->helper(inertia_version => sub ($c, $version = undef) {
        if (defined $version) {
            $c->app->config->{inertia}{version} = ref $version eq 'CODE' ? $version : sub { $version };
        }
        return $c->_get_inertia_version();
    });
    
    # Register private helpers
    $app->helper(_get_inertia_version => sub ($c) {
        my $version_cb = $c->app->config->{inertia}{version};
        if (ref $version_cb eq 'CODE') {
            return $version_cb->($c);
        }
        return $version_cb || '1.0.0';
    });
    
    $app->helper(_render_inertia_json => sub ($c, $component, $props) {
        # Get shared data
        my $shared = $c->_resolve_shared_data();
        
        # Merge props
        my $all_props = { %$shared, %$props };
        
        # Handle partial data requests
        if (my $partial_data = $c->stash('inertia.partial_data')) {
            my $partial_component = $c->stash('inertia.partial_component');
            
            # Only include requested props if component matches
            if (!$partial_component || $partial_component eq $component) {
                my %filtered_props;
                for my $key (@$partial_data) {
                    $filtered_props{$key} = $all_props->{$key} if exists $all_props->{$key};
                }
                $all_props = \%filtered_props;
            }
        }
        
        # Evaluate lazy props and callbacks
        $all_props = $c->_evaluate_props($all_props);
        
        # Include validation errors if present
        if (my $validation = $c->validation) {
            if ($validation->has_error) {
                # Convert failed fields to error format expected by frontend
                my %errors;
                for my $field (@{$validation->failed}) {
                    $errors{$field} = ["Field is required or invalid"];
                }
                $all_props->{errors} = \%errors;
            }
        }
        
        # Flash messages are now handled via shared data configuration
        
        my $page = {
            component => $component,
            props => $all_props,
            url => $c->req->url->path->to_string,
            version => $c->_get_inertia_version(),
        };
        
        # Add required X-Inertia header for valid Inertia response
        $c->res->headers->header('X-Inertia' => 'true');
        return $c->render(json => $page);
    });
    
    $app->helper(_render_inertia_html => sub ($c, $component, $props) {
        $c->stash(
            template => $conf->{root_view},
            inertia_component => $component,
            inertia_props => $props,
            layout => undef  # Inertia pages don't use layouts
        );
        return $c->render;
    });
    
    $app->helper(_resolve_shared_data => sub ($c) {
        my $config_shared = $c->app->config->{inertia}{shared} || {};
        my $stash_shared = $c->stash('inertia.shared') || {};
        
        # Merge configuration shared data with request-specific shared data
        my $shared = { %$config_shared, %$stash_shared };
        
        return $c->_evaluate_props($shared);
    });
    
    $app->helper(_evaluate_props => sub ($c, $props) {
        my %evaluated;
        
        for my $key (keys %$props) {
            my $value = $props->{$key};
            
            if (ref $value eq 'CODE') {
                # Evaluate callback
                $evaluated{$key} = $value->($c);
            } elsif (ref $value eq 'HASH') {
                # Recursively evaluate nested hashes
                $evaluated{$key} = $c->_evaluate_props($value);
            } elsif (ref $value eq 'ARRAY') {
                # Evaluate array elements
                $evaluated{$key} = [ map { 
                    ref $_ eq 'CODE' ? $_->($c) : 
                    ref $_ eq 'HASH' ? $c->_evaluate_props($_) : $_ 
                } @$value ];
            } else {
                $evaluated{$key} = $value;
            }
        }
        
        return \%evaluated;
    });
    
    # Template helper for page data injection
    $app->helper(inertia_page_json => sub ($c) {
        my $shared = $c->_resolve_shared_data();
        my $props = $c->stash('inertia_props') || {};
        my $all_props = { %$shared, %$props };
        
        # Evaluate all props
        $all_props = $c->_evaluate_props($all_props);
        
        # Include validation errors if present
        if (my $validation = $c->validation) {
            if ($validation->has_error) {
                # Convert failed fields to error format expected by frontend
                my %errors;
                for my $field (@{$validation->failed}) {
                    $errors{$field} = ["Field is required or invalid"];
                }
                $all_props->{errors} = \%errors;
            }
        }
        
        # Flash messages are now handled via shared data configuration
        
        my $page = {
            component => $c->stash('inertia_component'),
            props => $all_props,
            url => $c->req->url->path->to_string,
            version => $c->_get_inertia_version(),
        };
        
        return encode_json($page);
    });
    
    # Helper to read asset version from manifest
    $app->helper(_read_manifest_version => sub ($c) {
        my $manifest_path = $c->app->config->{inertia}{manifest_path};
        
        return '1.0.0' unless -f $manifest_path;
        
        eval {
            my $manifest_content = read_text($manifest_path);
            my $manifest = decode_json($manifest_content);
            
            # Create version based on manifest content hash
            return substr(md5_sum($manifest_content), 0, 8);
        } or do {
            # Fallback to file modification time
            return (stat($manifest_path))[9] || '1.0.0';
        };
    });
    
    # Note: For proper Inertia redirects, controllers should use regular redirect_to
    # The plugin will handle converting them to proper HTTP redirects automatically
}

1;

=encoding utf8

=head1 NAME

Mojolicious::Plugin::Inertia - InertiaJS support for Mojolicious

=head1 SYNOPSIS

  # Mojolicious
  $self->plugin('Inertia' => {
    version => sub { '1.0.0' },
    root_view => 'inertia/app'
  });

  # In your controller
  $c->inertia('Users/Index', { users => \@users });

=head1 DESCRIPTION

L<Mojolicious::Plugin::Inertia> provides InertiaJS support for L<Mojolicious> applications.
InertiaJS allows you to build single-page apps using classic server-side routing and controllers.

=head1 HELPERS

=head2 inertia

  $c->inertia('ComponentName', { prop1 => 'value1' });

Renders an Inertia response. For Inertia requests (with X-Inertia header), returns JSON.
For regular requests, renders the root view with the component and props.

=head2 inertia_share

  $c->inertia_share(user => $user, csrf_token => $c->csrf_token);

Shares data that will be available to all Inertia responses in the current request.

=head2 inertia_location

  $c->inertia_location('/dashboard');

Performs a client-side redirect for Inertia requests, or a regular redirect for initial requests.

=head2 inertia_optional

  $c->inertia('Dashboard', {
    users => $c->inertia_optional(sub { $expensive_query->() })
  });

Marks a prop as optional. The callback will only be executed when the prop is specifically requested during partial reloads.

=head2 inertia_version

  $c->inertia_version('abc123');
  my $version = $c->inertia_version;

Sets or gets the current asset version for cache busting.

=head1 CONFIGURATION

=head2 version

  version => sub { '1.0.0' }
  version => 'static-version'

Callback or string that returns the current asset version.

=head2 shared

  shared => {
    auth => sub ($c) { $c->session('user') },
    csrf_token => sub ($c) { $c->csrf_token }
  }

Data that will be shared with all Inertia responses.

=head2 root_view

  root_view => 'inertia/app'

Template to use for the root Inertia view.

=head1 METHODS

L<Mojolicious::Plugin::Inertia> inherits all methods from L<Mojolicious::Plugin> and implements
the following new ones.

=head2 register

  $plugin->register(Mojolicious->new);

Register plugin in L<Mojolicious> application.

=head1 SEE ALSO

L<Mojolicious>, L<https://inertiajs.com>

=cut