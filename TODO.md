# Mojolicious::Plugin::Inertia - TODO List

This document tracks missing features, critical issues, and improvements needed for production readiness.

## 📊 Current Status

**Feature Completion**: ~70% of InertiaJS protocol implemented

| Category | Completion | Status |
|----------|------------|--------|
| Core Protocol | 85% | ✅ Good |
| Request/Response | 90% | ✅ Good |
| Navigation | 60% | ⚠️ Needs work |
| Forms & Validation | 50% | ⚠️ Missing file uploads |
| Asset Management | 90% | ✅ Good |
| Advanced Features | 20% | ❌ Mostly missing |

---

## 🎯 Priority 1: Critical Issues (Must Fix Before Production)

### 1. Implement automatic 303 redirect conversion for PUT/PATCH/DELETE requests

**Priority**: 🔴 Critical
**Effort**: Small
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:68`

**Problem**: According to InertiaJS protocol, redirects after PUT/PATCH/DELETE must use 303 status to prevent browser resubmission issues.

**Implementation**:
```perl
# Add after before_dispatch hook in register() method
$app->hook(after_dispatch => sub ($c) {
    return unless $c->stash('inertia.request');

    # Check if this is a redirect response (3xx status)
    my $status = $c->res->code;
    return unless $status >= 300 && $status < 400;

    # Convert 302 to 303 for PUT/PATCH/DELETE requests
    my $method = $c->req->method;
    if ($method =~ /^(PUT|PATCH|DELETE)$/ && $status == 302) {
        $c->res->code(303);
    }
});
```

**Test**: Submit a form with DELETE method, verify response is 303 not 302

---

### 2. Fix validation error messages to use actual Mojolicious validation errors

**Priority**: 🔴 Critical
**Effort**: Medium
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:143-151`

**Problem**: All validation errors show the same generic message "Field is required or invalid" instead of specific error details.

**Implementation**:
```perl
# Replace the generic error message logic at line 146-151
if (my $validation = $c->validation) {
    if ($validation->has_error) {
        my %errors;
        for my $field (@{$validation->failed}) {
            # Get actual error messages from validation
            my $error_details = $validation->error($field);
            if ($error_details && @$error_details) {
                # Format: ['field_name', 'check_name', 'result']
                my $check_name = $error_details->[1] || 'invalid';
                $errors{$field} = [$c->_format_validation_error($field, $check_name)];
            } else {
                $errors{$field} = ["The $field field is invalid"];
            }
        }
        $all_props->{errors} = \%errors;
    }
}

# Add helper method for formatting
$app->helper(_format_validation_error => sub ($c, $field, $check) {
    my %messages = (
        required => "The $field field is required",
        size => "The $field field has invalid length",
        like => "The $field field format is invalid",
    );
    return $messages{$check} || "The $field field is invalid";
});
```

**Test**: Trigger validation errors, check that error messages are specific and helpful

---

### 3. Add file upload support with multipart/form-data handling

**Priority**: 🔴 Critical
**Effort**: Large
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:48`

**Problem**: File uploads are not handled. InertiaJS automatically converts requests with files to FormData, which requires multipart/form-data support.

**Implementation**:
```perl
# In before_dispatch hook, after JSON handling (around line 48), add:
# Handle multipart/form-data (file uploads)
if ($c->req->method ne 'GET' && $c->req->headers->content_type &&
    $c->req->headers->content_type =~ m{^multipart/form-data}) {

    $c->stash('inertia.has_files' => 1);

    # Merge upload objects into params for easy access
    my $uploads = $c->req->uploads;
    for my $name (keys %$uploads) {
        my $upload = $uploads->{$name};
        # Store upload objects in stash for controller access
        $c->stash("upload.$name" => $upload);
    }
}

# Add helper to check for files
$app->helper(inertia_has_files => sub ($c) {
    return $c->stash('inertia.has_files') || 0;
});
```

**Additional Requirements**:
- Support for `forceFormData` option
- Handle nested file objects in arrays/hashes
- Document file upload workflow in POD

**Test**: Create file upload controller action, test with multipart/form-data

---

### 4. Cache Vite manifest parsing to avoid reading file on every request

**Priority**: 🔴 Critical (Performance)
**Effort**: Small
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:248-263`

**Problem**: Manifest file is read and parsed on every request, causing unnecessary I/O.

**Implementation**:
```perl
# Replace _read_manifest_version helper (line 248-263)
$app->helper(_read_manifest_version => sub ($c) {
    my $manifest_path = $c->app->config->{inertia}{manifest_path};

    # Check cache first
    my $cache_key = 'inertia.manifest_version';
    if (my $cached = $c->app->{$cache_key}) {
        # In production, cache indefinitely
        # In development, cache for 1 second
        my $is_dev = ($ENV{MOJO_MODE} || 'development') eq 'development';
        my $cache_time = $cached->{time} || 0;
        my $cache_ttl = $is_dev ? 1 : 3600;

        if (time - $cache_time < $cache_ttl) {
            return $cached->{version};
        }
    }

    return '1.0.0' unless -f $manifest_path;

    my $version = eval {
        my $manifest_content = Mojo::File->new($manifest_path)->slurp;
        substr(md5_sum($manifest_content), 0, 8);
    } || (stat($manifest_path))[9] || '1.0.0';

    # Cache the result
    $c->app->{$cache_key} = {
        version => $version,
        time => time
    };

    return $version;
});
```

**Test**: Benchmark requests, verify manifest is only read once (or every 1s in dev mode)

---

### 5. Fix JSON body parameter handling for nested objects and arrays

**Priority**: 🔴 Critical
**Effort**: Medium
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:38-48`

**Problem**: Current implementation flattens nested JSON objects incorrectly, breaking complex form data.

**Implementation**:
```perl
# Replace the JSON data merge logic (line 43-47)
if ($json_data && ref $json_data eq 'HASH') {
    # Store JSON data for validation access
    $c->stash('inertia.json_params' => $json_data);

    # Recursive function to flatten nested data
    my $flatten;
    $flatten = sub {
        my ($data, $prefix) = @_;
        my $body_params = $c->req->body_params;

        for my $key (keys %$data) {
            my $full_key = $prefix ? "${prefix}.${key}" : $key;
            my $value = $data->{$key};

            if (ref $value eq 'HASH') {
                $flatten->($value, $full_key);
            } elsif (ref $value eq 'ARRAY') {
                for my $i (0 .. $#$value) {
                    my $item = $value->[$i];
                    if (ref $item eq 'HASH') {
                        $flatten->($item, "${full_key}.${i}");
                    } else {
                        $body_params->param("${full_key}.${i}" => $item);
                    }
                }
            } else {
                $body_params->param($full_key => $value);
            }
        }
    };

    $flatten->($json_data, '');
}

# Add helper to get nested JSON values
$app->helper(json_param => sub ($c, $path) {
    my $json_data = $c->stash('inertia.json_params') || {};
    my @parts = split /\./, $path;
    my $value = $json_data;
    for my $part (@parts) {
        return undef unless ref $value eq 'HASH' || ref $value eq 'ARRAY';
        $value = ref $value eq 'ARRAY' ? $value->[$part] : $value->{$part};
    }
    return $value;
});
```

**Test**: POST nested JSON `{user: {name: "x", address: {city: "y"}}}`, verify accessible via `$c->json_param('user.address.city')`

---

## 🎯 Priority 2: Important for Robustness

### 6. Add X-Inertia-Error-Bag header support for multiple forms

**Priority**: 🟡 High
**Effort**: Small
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:67, 143-151`

**Problem**: Multiple forms on the same page can't have separate error bags, causing error pollution.

**Implementation**:
```perl
# In before_dispatch hook (around line 67), add:
if (my $error_bag = $c->req->headers->header('X-Inertia-Error-Bag')) {
    $c->stash('inertia.error_bag' => $error_bag);
}

# Update validation error handling (line 143-151) to use error bags:
if ($validation->has_error) {
    my %errors;
    # ... error building code ...

    my $error_bag = $c->stash('inertia.error_bag') || 'default';
    if ($error_bag eq 'default') {
        $all_props->{errors} = \%errors;
    } else {
        # Nested error bags
        $all_props->{errors} = { $error_bag => \%errors };
    }
}
```

**Test**: Submit two forms with different error bags, verify errors don't mix

---

### 7. Distinguish between internal and external redirects (avoid 409 for internal)

**Priority**: 🟡 High
**Effort**: Small
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:87-94`

**Problem**: `inertia_location()` always returns 409, even for internal redirects where standard 302/303 works fine. The 409 should only be used for external redirects or asset version mismatches.

**Implementation**:
```perl
# Update inertia_location helper (line 87-94)
$app->helper(inertia_location => sub ($c, $url) {
    if ($c->stash('inertia.request')) {
        # Check if URL is external
        my $is_external = $url =~ m{^https?://} &&
                         $url !~ m{^https?://\Q$c->req->url->base->host\E};

        if ($is_external) {
            # External redirect: use 409 with X-Inertia-Location
            $c->res->headers->header('X-Inertia-Location' => $url);
            return $c->render(status => 409, json => {});
        } else {
            # Internal redirect: normal 302/303 redirect
            # Will be converted to 303 by after_dispatch hook if needed
            return $c->redirect_to($url);
        }
    } else {
        return $c->redirect_to($url);
    }
});
```

**Test**: Redirect to same domain (should be 302/303) vs external (should be 409)

---

### 8. Add method spoofing support (_method field) for file uploads

**Priority**: 🟡 High
**Effort**: Small
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:25`

**Problem**: File uploads can't use PUT/PATCH due to browser limitations. InertiaJS uses `_method` field for method spoofing.

**Implementation**:
```perl
# In before_dispatch hook, early (around line 25), add:
# Handle method spoofing for file uploads
if ($c->req->method eq 'POST') {
    my $spoofed_method = $c->param('_method') ||
                        $c->req->headers->header('X-HTTP-Method-Override');

    if ($spoofed_method && $spoofed_method =~ /^(PUT|PATCH|DELETE)$/i) {
        $c->req->method(uc $spoofed_method);
        $c->stash('inertia.spoofed_method' => 1);
    }
}
```

**Test**: POST with `_method=PUT` and file, verify treated as PUT request

---

### 9. Add error handling with try/catch blocks in template rendering

**Priority**: 🟡 Medium
**Effort**: Small
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:168-176`

**Problem**: Template rendering errors cause unhandled exceptions instead of graceful fallback.

**Implementation**:
```perl
# Update _render_inertia_html helper (line 168-176)
$app->helper(_render_inertia_html => sub ($c, $component, $props) {
    eval {
        $c->stash(
            template => $conf->{root_view},
            inertia_component => $component,
            inertia_props => $props,
            layout => undef
        );
        $c->render;
    } or do {
        my $error = $@ || 'Unknown error';
        $c->app->log->error("Inertia template render error: $error");

        # Fallback: render JSON even for non-Inertia requests
        $c->stash('inertia.request' => 1);
        return $c->_render_inertia_json($component, $props);
    };
});
```

**Test**: Delete app.html.ep template, verify graceful fallback to JSON

---

### 10. Add comprehensive POD documentation for all helpers and configuration

**Priority**: 🟡 Medium
**Effort**: Large
**Files**: `lib/Mojolicious/Plugin/Inertia.pm:272` onwards

**Problem**: Current POD is minimal. Need complete documentation for CPAN release.

**Required Sections**:
```perl
=head1 HELPERS

=head2 inertia
  $c->inertia('ComponentName', { prop1 => 'value1' });
  [Full examples, parameters, return values]

=head2 inertia_share
  $c->inertia_share(user => $user_obj, csrf => $token);
  [Examples of callbacks, nested data]

=head2 inertia_location
  $c->inertia_location('https://external.com/path');
  [Explain internal vs external, 409 vs 302/303]

=head2 inertia_optional
  my $expensive_data = $c->inertia_optional(sub { ... });
  [Lazy evaluation during partial reloads]

=head1 CONFIGURATION

=head2 version
  [Examples with manifest, git hash, timestamp]

=head2 shared
  [Examples with callbacks, lazy evaluation]

=head1 ADVANCED FEATURES

=head2 Partial Reloads
=head2 File Uploads
=head2 Validation Errors
=head2 Flash Messages

=head1 ERROR HANDLING

=head1 EXAMPLES

=head2 Basic CRUD Application
=head2 File Upload Form
=head2 Multi-Step Wizard

=head1 SEE ALSO

L<Mojolicious>, L<https://inertiajs.com>
```

**Test**: Run `perldoc lib/Mojolicious/Plugin/Inertia.pm`, verify completeness

---

## 🎯 Priority 3: Nice-to-Have Features (Future)

### 11. Add prefetch support (X-Inertia-Prefetch header)

**Priority**: 🟢 Low
**Effort**: Medium

**Purpose**: Allow prefetching pages without executing side effects (database writes, emails, etc.)

**Implementation**:
```perl
# Detect prefetch header
if (my $prefetch = $c->req->headers->header('X-Inertia-Prefetch')) {
    $c->stash('inertia.prefetch' => 1);
}

# Add helper to check prefetch mode
$app->helper(inertia_prefetch => sub ($c) {
    return $c->stash('inertia.prefetch') || 0;
});

# Usage in controllers:
unless ($c->inertia_prefetch) {
    # Only execute side effects if not prefetching
    $db->insert(...);
}
```

---

### 12. Add scroll preservation support

**Priority**: 🟢 Low
**Effort**: Large

**Purpose**: Preserve scroll positions when navigating back/forward

**Notes**: Mostly client-side feature, may need server-side hints

---

### 13. Add infinite scroll support (X-Inertia-Infinite-Scroll-Merge-Intent)

**Priority**: 🟢 Low
**Effort**: Medium

**Purpose**: Support infinite scroll pagination patterns

**Implementation**:
```perl
if (my $merge_intent = $c->req->headers->header('X-Inertia-Infinite-Scroll-Merge-Intent')) {
    $c->stash('inertia.merge_intent' => $merge_intent); # 'prepend' or 'append'
}
```

---

### 14. Add SSR (Server-Side Rendering) support

**Priority**: 🟢 Low
**Effort**: Very Large

**Purpose**: Improve SEO and initial page load performance

**Notes**: Requires Node.js integration for rendering Svelte components server-side

---

### 15. Add async/deferred props support

**Priority**: 🟢 Low
**Effort**: Medium

**Purpose**: Alternative to lazy props that load after initial page render

---

## 📋 Known Issues to Document

### Issue 1: Flash messages may be lost with regular redirects
**Location**: `lib/InertiaTest/Controller/Example.pm:44`

Using `redirect_to()` instead of `inertia_location()` causes flash messages to be lost on Inertia requests because flash data isn't included in JSON response.

**Fix**: Update all controllers to use `inertia_location()` for redirects

---

### Issue 2: Potential race conditions with shared data
**Location**: `lib/Mojolicious/Plugin/Inertia.pm:80-84`

Shared data stored in stash could have race conditions in async environments.

**Investigation needed**: Test with concurrent requests

---

### Issue 3: Memory leaks with optional props
**Location**: `lib/Mojolicious/Plugin/Inertia.pm:97-99`

Callbacks in `inertia_optional` aren't tracked and could accumulate in long-lived apps.

**Investigation needed**: Monitor memory usage in production

---

## 🧪 Testing Requirements

Each implemented feature should include:

1. **Unit tests** in `t/inertia.t`
2. **Integration tests** with example controllers
3. **Client-side tests** (if applicable)
4. **Documentation** in POD

**Test Coverage Goal**: >90% for core plugin code

---

## 📚 Documentation Needs

- [ ] Complete POD documentation
- [ ] Migration guide from other frameworks
- [ ] Best practices guide
- [ ] Common patterns cookbook
- [ ] Troubleshooting guide
- [ ] Performance tuning guide

---

## 🚀 Release Checklist (for CPAN)

- [ ] All Priority 1 tasks complete
- [ ] All Priority 2 tasks complete
- [ ] Test coverage >90%
- [ ] Complete POD documentation
- [ ] MANIFEST.SKIP configured
- [ ] META.json generated
- [ ] LICENSE file added
- [ ] Changes/changelog file
- [ ] Example applications
- [ ] Performance benchmarks

---

## 📊 Progress Tracking

Track completion with checkboxes:

### Priority 1 (Critical)
- [ ] Task 1: 303 redirect conversion
- [ ] Task 2: Fix validation messages
- [ ] Task 3: File upload support
- [ ] Task 4: Cache manifest parsing
- [ ] Task 5: Fix JSON parameter handling

### Priority 2 (Important)
- [ ] Task 6: Error bag support
- [ ] Task 7: Internal vs external redirects
- [ ] Task 8: Method spoofing
- [ ] Task 9: Template error handling
- [ ] Task 10: POD documentation

### Priority 3 (Future)
- [ ] Task 11: Prefetch support
- [ ] Task 12: Scroll preservation
- [ ] Task 13: Infinite scroll
- [ ] Task 14: SSR support
- [ ] Task 15: Async/deferred props

---

**Last Updated**: 2025-11-05
**Version**: 0.01 (Pre-release)
