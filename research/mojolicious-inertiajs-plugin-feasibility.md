# Mojolicious InertiaJS Plugin Feasibility Research

## Executive Summary

InertiaJS is a protocol and library that allows building single-page applications (SPAs) using classic server-side routing and controllers. Unlike traditional SPAs, InertiaJS lets you render React, Vue, or Svelte components server-side while maintaining the simplicity of traditional web applications.

**Feasibility Assessment**: ✅ **HIGHLY FEASIBLE**

A Mojolicious plugin for InertiaJS is not only possible but would fit naturally into the Mojolicious ecosystem. The protocol requirements align well with Mojolicious's request/response cycle, hook system, and plugin architecture.

## What is InertiaJS?

InertiaJS bridges the gap between traditional server-rendered applications and modern SPAs by:
- Using server-side routing (no client-side router needed)
- Rendering pages as JSON for XHR requests and HTML for initial loads
- Enabling component-based frontend development with traditional backend patterns
- Providing automatic asset versioning and smart partial reloads

## InertiaJS Protocol Analysis

### Request Flow

1. **Initial Request**: Regular HTTP request returns full HTML page with InertiaJS client
2. **Subsequent Requests**: XHR requests with `X-Inertia: true` header return JSON responses
3. **Asset Versioning**: Client sends `X-Inertia-Version` header for cache busting
4. **Partial Reloads**: Selective prop loading via `X-Inertia-Partial-Data` header

### Required Headers

**Request Headers:**
```
X-Inertia: true
X-Inertia-Version: [asset-version-hash]
X-Requested-With: XMLHttpRequest
X-Inertia-Partial-Data: prop1,prop2,prop3  # For partial reloads
X-Inertia-Partial-Component: ComponentName  # For partial reloads
```

**Response Headers:**
```
Content-Type: application/json
X-Inertia-Location: /redirect/path  # For 409 responses
```

### JSON Response Format

```json
{
  "component": "Users/Index",
  "props": {
    "users": [...],
    "auth": { "user": {...} }
  },
  "url": "/users",
  "version": "abc123def456",
  "encryptHistory": false,
  "clearHistory": false
}
```

### Error Handling

- **409 Conflict**: Asset version mismatch triggers full page reload
- **422 Unprocessable Entity**: Validation errors with form data
- **Redirects**: 302 redirects converted to 303 for PUT/PATCH/DELETE

## Mojolicious Plugin Architecture

### Plugin Structure

```perl
package Mojolicious::Plugin::Inertia;
use Mojo::Base 'Mojolicious::Plugin', -signatures;

sub register ($self, $app, $config) {
    # Plugin initialization
    # Register helpers
    # Setup hooks
    # Configure rendering
}
```

### Integration Points

**Hooks Available:**
- `before_dispatch`: Request preprocessing
- `around_dispatch`: Wrap entire request cycle
- `after_render`: Response post-processing

**Helpers System:**
- Add `$c->inertia()` helper for rendering
- Add `$c->inertia_share()` for shared data
- Add application-level configuration helpers

## Implementation Strategy

### Approach 1: Hook-Based Middleware (Recommended)

**Pros:**
- Follows Mojolicious patterns
- Non-invasive integration
- Works with existing routes
- Easy to enable/disable

**Implementation:**
```perl
# In plugin register method
$app->hook(before_dispatch => sub ($c) {
    return unless $c->req->headers->header('X-Inertia');
    
    # Set up Inertia request context
    $c->stash('inertia.request' => 1);
    
    # Version checking
    my $client_version = $c->req->headers->header('X-Inertia-Version');
    my $server_version = $c->app->inertia_version;
    
    if ($client_version && $client_version ne $server_version) {
        return $c->render(status => 409, json => {}, 
                         'X-Inertia-Location' => $c->req->url->to_abs);
    }
});

$app->hook(around_action => sub ($next, $c, $action, $last) {
    my $result = $next->();
    
    # Post-process Inertia responses
    if ($c->stash('inertia.request') && !$c->res->is_finished) {
        $c->_handle_inertia_response();
    }
    
    return $result;
});
```

### Approach 2: Custom Renderer

**Pros:**
- Clean separation of concerns
- Leverage existing render system
- Type safety with handlers

**Implementation:**
```perl
# Register custom handler
$app->renderer->add_handler(inertia => sub ($renderer, $c, $output, $options) {
    my $component = $options->{component} || $options->{template};
    my $props = $options->{props} || {};
    
    $$output = $c->_build_inertia_response($component, $props);
});

# Usage in controllers
$c->render(handler => 'inertia', component => 'Users/Index', props => {
    users => \@users
});
```

### Approach 3: Helper-Based (Most Mojolicious-like)

**Pros:**
- Idiomatic Mojolicious code
- Familiar to Mojolicious developers
- Flexible and extensible

**Implementation:**
```perl
# Helper method
$app->helper(inertia => sub ($c, $component, $props = {}) {
    if ($c->req->headers->header('X-Inertia')) {
        return $c->render(json => {
            component => $component,
            props => { %{$c->stash('inertia.shared') || {}}, %$props },
            url => $c->req->url->path->to_string,
            version => $c->app->config->{inertia_version} || '',
        });
    } else {
        # Render full page with Inertia app
        return $c->render(
            template => 'inertia/app',
            component => $component,
            props => $props
        );
    }
});
```

## Core Plugin Components

### 1. Configuration System

```perl
# Application setup
$app->plugin('Inertia' => {
    version => sub { ... },           # Asset version callback
    ssr => {
        enabled => 0,
        url => 'http://localhost:13714'
    },
    shared => {                       # Always available props
        auth => sub ($c) { $c->session('user') },
        csrf_token => sub ($c) { $c->csrf_token },
        flash => sub ($c) { $c->flash }
    },
    root_view => 'inertia/app',      # Template for initial page load
});
```

### 2. Helpers and Methods

```perl
# Main rendering helper
$c->inertia('Users/Index', { users => \@users });

# Shared data helper  
$c->inertia_share(flash_message => 'Success!');

# Location helper (redirects)
$c->inertia_location('/dashboard');

# Version helper
$app->inertia_version('abc123');
```

### 3. Template Integration

```html
<!-- inertia/app.html.ep -->
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>My App</title>
    
    %= asset 'app.css'
</head>
<body>
    <div id="app" data-page="<%= inertia_page_json %>"></div>
    %= asset 'app.js'
</body>
</html>
```

### 4. Asset Version Management

```perl
# Various versioning strategies
my $strategies = {
    manifest => sub { 
        # Read from Vite/Webpack manifest
        state $version = _read_manifest_version();
    },
    file_hash => sub {
        # Hash of public assets
        state $version = _hash_public_directory();
    },
    git_hash => sub {
        # Use git commit hash
        state $version = `git rev-parse HEAD`;
    },
    timestamp => sub {
        # Simple timestamp
        state $version = time();
    }
};
```

## API Design Examples

### Basic Usage

```perl
# In your Mojolicious app
sub startup ($self) {
    $self->plugin('Inertia' => {
        version => sub { '1.0.0' },
        shared => {
            auth => sub ($c) { $c->session('user') }
        }
    });
}

# In your controller
package MyApp::Controller::Users;
use Mojo::Base 'Mojolicious::Controller', -signatures;

sub index ($self) {
    my @users = $self->app->db->select('users')->hashes;
    $self->inertia('Users/Index', { users => \@users });
}

sub show ($self) {
    my $user = $self->app->db->select('users', '*', { id => $self->param('id') })->hash;
    $self->inertia('Users/Show', { user => $user });
}

sub create ($self) {
    my $validation = $self->validation;
    $validation->required('name')->size(1, 50);
    $validation->required('email')->like(qr/@/);
    
    if ($validation->has_error) {
        # Validation errors automatically included in response
        return $self->inertia('Users/Create');
    }
    
    my $user_id = $self->app->db->insert('users', $validation->output)->last_insert_id;
    $self->flash(success => 'User created!');
    $self->redirect_to('user_show', id => $user_id);
}
```

### Advanced Features

```perl
# Partial reloads
sub index ($self) {
    my $props = {
        users => sub { $self->app->db->select('users')->hashes },
        filters => { status => $self->param('status') },
        pagination => sub { ... }
    };
    
    $self->inertia('Users/Index', $props);
}

# Shared data modification
$self->inertia_share(
    flash => { success => 'Operation completed!' },
    permissions => $self->current_user->permissions
);

# Optional props
$self->inertia('Dashboard', {
    stats => $self->inertia_optional(sub { $self->_expensive_stats_query }),
    user_count => sub { $self->app->db->select('users', [\'count(*)'])->array->[0] }
});
```

## Challenges and Solutions

### 1. Asset Version Management

**Challenge**: Mojolicious doesn't have built-in asset versioning like Laravel's Mix.

**Solutions:**
- Integrate with Vite/Webpack manifest files
- Use git commit hashes
- File modification time hashing
- Plugin-configurable version callbacks

### 2. JSON Serialization

**Challenge**: Perl objects don't serialize to JSON cleanly by default.

**Solutions:**
- Use Mojo::JSON with custom serialization
- Implement TO_JSON methods for objects
- Provide serialization helpers for common patterns
- Support for lazy evaluation to avoid unnecessary computation

### 3. Template Integration

**Challenge**: Seamless integration between initial HTML and subsequent JSON responses.

**Solutions:**
- Custom template helpers
- Automatic page data injection
- Support for CSP (Content Security Policy)
- Integration with existing Mojolicious asset pipeline

### 4. Error Handling

**Challenge**: Proper error serialization and validation error formatting.

**Solutions:**
- Hook into Mojolicious exception handling
- Custom error formatters for Inertia responses
- Validation error transformation helpers
- Support for both development and production error modes

## Comparison with Other Implementations

### Laravel (PHP)
- **Strengths**: Official support, rich ecosystem, Laravel ecosystem integration
- **Patterns**: Middleware-based, heavy use of magic methods, facade pattern
- **Learnings**: Shared data architecture, asset version management

### Rails (Ruby)
- **Strengths**: Clean API, good convention over configuration
- **Patterns**: Module-based, helper methods, Rails conventions
- **Learnings**: Partial reload implementation, SSR integration

### Django (Python)
- **Strengths**: Flexible serialization, good error handling
- **Patterns**: Decorator-based, explicit configuration
- **Learnings**: Custom JSON encoding, CSRF handling

### Mojolicious Advantages

1. **Flexibility**: Hooks and helpers allow multiple integration approaches
2. **Simplicity**: No magic, clear control flow
3. **Performance**: Built-in async capabilities for SSR
4. **Standards**: Strong HTTP foundation, proper header handling
5. **Testing**: Excellent testing framework integration

## Implementation Recommendations

### Phase 1: Core Plugin (MVP)

1. **Basic Inertia Helper**: `$c->inertia($component, $props)`
2. **Request Detection**: Via `before_dispatch` hook
3. **Simple Asset Versioning**: File-based or callback
4. **Template Integration**: Basic HTML wrapper template
5. **Error Handling**: Basic JSON error responses

### Phase 2: Enhanced Features

1. **Shared Data System**: Global and per-request shared props
2. **Advanced Asset Versioning**: Manifest file integration
3. **Partial Reloads**: Optimize data transfer
4. **Validation Integration**: Seamless validation error handling
5. **Optional Props**: Performance optimization for expensive props

### Phase 3: Advanced Integration

1. **SSR Support**: Server-side rendering via Node.js
2. **Development Tools**: Debug helpers, logging
3. **Testing Helpers**: Test utilities for Inertia apps
4. **Asset Pipeline Integration**: Vite, Webpack, esbuild
5. **Documentation and Examples**: Comprehensive guides

### Recommended Plugin Structure

```
Mojolicious-Plugin-Inertia/
├── lib/
│   └── Mojolicious/
│       └── Plugin/
│           ├── Inertia.pm           # Main plugin
│           └── Inertia/
│               ├── Helpers.pm       # Helper methods
│               ├── Renderer.pm      # Custom renderer
│               ├── AssetVersion.pm  # Version management
│               └── SSR.pm           # Server-side rendering
├── templates/
│   └── inertia/
│       └── app.html.ep              # Default root template
├── t/
│   ├── basic.t
│   ├── helpers.t
│   ├── rendering.t
│   └── assets.t
└── examples/
    ├── basic-app/
    ├── todo-list/
    └── blog/
```

### Sample Implementation Skeleton

```perl
package Mojolicious::Plugin::Inertia;
use Mojo::Base 'Mojolicious::Plugin', -signatures;
use Mojo::JSON qw(encode_json decode_json);
use Mojo::Util qw(md5_sum);

our $VERSION = '0.01';

sub register ($self, $app, $config = {}) {
    # Configuration with defaults
    my $conf = {
        version => $config->{version} || sub { '1.0.0' },
        shared => $config->{shared} || {},
        root_view => $config->{root_view} || 'inertia/app',
        ssr => $config->{ssr} || { enabled => 0 },
        %$config
    };
    
    # Store configuration
    $app->config->{inertia} = $conf;
    
    # Register request detection hook
    $app->hook(before_dispatch => sub ($c) {
        return unless my $inertia_header = $c->req->headers->header('X-Inertia');
        
        $c->stash('inertia.request' => 1);
        $c->res->headers->vary('X-Inertia');
        
        # Version checking
        my $client_version = $c->req->headers->header('X-Inertia-Version') || '';
        my $server_version = ref $conf->{version} eq 'CODE' 
            ? $conf->{version}->($c) 
            : $conf->{version};
            
        if ($client_version && $client_version ne $server_version) {
            $c->res->headers->header('X-Inertia-Location' => $c->req->url->to_abs);
            return $c->render(status => 409, json => {});
        }
    });
    
    # Register main helper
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
    });
    
    # Register private helpers
    $app->helper(_render_inertia_json => sub ($c, $component, $props) {
        my $shared = $c->stash('inertia.shared') || {};
        my $all_props = { %$shared, %$props };
        
        # Handle optional props evaluation
        for my $key (keys %$all_props) {
            if (ref $all_props->{$key} eq 'CODE') {
                $all_props->{$key} = $all_props->{$key}->();
            }
        }
        
        my $page = {
            component => $component,
            props => $all_props,
            url => $c->req->url->path->to_string,
            version => $c->app->config->{inertia}{version}->($c),
        };
        
        return $c->render(json => $page);
    });
    
    $app->helper(_render_inertia_html => sub ($c, $component, $props) {
        $c->stash(
            template => $conf->{root_view},
            inertia_component => $component,
            inertia_props => $props
        );
        return $c->render;
    });
    
    # Template helper for page data
    $app->helper(inertia_page_json => sub ($c) {
        my $shared = $c->stash('inertia.shared') || {};
        my $props = $c->stash('inertia_props') || {};
        my $all_props = { %$shared, %$props };
        
        # Evaluate optional props
        for my $key (keys %$all_props) {
            if (ref $all_props->{$key} eq 'CODE') {
                $all_props->{$key} = $all_props->{$key}->();
            }
        }
        
        my $page = {
            component => $c->stash('inertia_component'),
            props => $all_props,
            url => $c->req->url->path->to_string,
            version => $conf->{version}->($c),
        };
        
        return encode_json($page);
    });
}

1;
```

## Conclusion

Creating a Mojolicious plugin for InertiaJS is not only feasible but would be a valuable addition to the Mojolicious ecosystem. The protocol requirements align well with Mojolicious's architecture, and the plugin would provide a modern, clean way to build SPAs while maintaining the simplicity and flexibility that Mojolicious developers appreciate.

The recommended approach is to start with a helper-based implementation that feels natural to Mojolicious developers, then progressively add advanced features like SSR, enhanced asset management, and development tools.

This implementation would offer several advantages over existing solutions:
- True to Mojolicious philosophy of simplicity and flexibility
- Non-magical, clear control flow
- Excellent performance characteristics
- Strong foundation for testing and debugging
- Seamless integration with existing Mojolicious applications

The plugin would fill an important gap in the Perl web development ecosystem and could attract developers looking for modern frontend solutions without the complexity of separate API backends.