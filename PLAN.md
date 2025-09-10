# Mojolicious InertiaJS Plugin Implementation Plan

## Overview

This plan outlines the implementation of a Mojolicious plugin for InertiaJS, along with a test application named "InertiaTest" that uses Svelte for the frontend. The implementation follows the recommendations from the feasibility study, using a helper-based approach that feels natural to Mojolicious developers.

## Project Structure

```
inertia-mojo/
├── cpanfile                         # Carton dependencies
├── app.pl                          # Main Mojolicious application script
├── lib/
│   ├── InertiaTest.pm             # Application class
│   ├── InertiaTest/
│   │   └── Controller/
│   │       ├── Example.pm         # Example controller with basic pages
│   │       └── Users.pm           # Users controller for CRUD demo
│   └── Mojolicious/
│       └── Plugin/
│           ├── Inertia.pm         # Main plugin file
│           └── Inertia/
│               ├── Helpers.pm     # Helper methods
│               ├── Renderer.pm    # Custom renderer
│               └── AssetVersion.pm # Version management
├── templates/
│   ├── layouts/
│   │   └── default.html.ep       # Default layout (fallback)
│   └── inertia/
│       └── app.html.ep            # Inertia root template
├── public/
│   └── dist/                      # Built frontend assets
├── client/                        # Svelte frontend
│   ├── package.json
│   ├── vite.config.js            # Vite for bundling
│   ├── src/
│   │   ├── app.js               # Inertia app initialization
│   │   ├── app.css              # Global styles
│   │   └── Pages/               # Svelte page components
│   │       ├── Home.svelte
│   │       ├── About.svelte
│   │       └── Users/
│   │           ├── Index.svelte
│   │           └── Show.svelte
│   └── dist/                     # Built assets (symlinked to public/dist)
├── t/                            # Tests
│   ├── basic.t
│   └── inertia.t
└── script/
    ├── setup.sh                  # Setup script for dependencies
    └── dev.sh                    # Development server runner
```

## Implementation Phases

### Phase 1: Core Setup and Basic Plugin (Priority: High)

#### 1.1 Initialize Project Structure
- Create directory structure
- Initialize git repository
- Create README.md with basic description

#### 1.2 Set Up Perl Dependencies
Create `cpanfile`:
```perl
requires 'Mojolicious', '>= 9.0';
requires 'Mojo::JSON';
requires 'Digest::MD5';
requires 'Path::Tiny';

# Development dependencies
on 'develop' => sub {
    requires 'Carton';
    requires 'Test::More';
    requires 'Test::Mojo';
};
```

#### 1.3 Create Basic Mojolicious Application
`app.pl`:
```perl
#!/usr/bin/env perl
use Mojolicious::Lite -signatures;
use lib 'lib';

plugin 'Inertia' => {
    version => sub { '1.0.0' },
    root_view => 'inertia/app'
};

get '/' => sub ($c) {
    $c->inertia('Home', { 
        title => 'Welcome to InertiaTest',
        time => time()
    });
};

app->start;
```

#### 1.4 Implement Core Plugin
`lib/Mojolicious/Plugin/Inertia.pm`:
- Request detection via `X-Inertia` header
- Version checking mechanism
- Basic `inertia` helper for rendering
- JSON/HTML response switching
- Shared data system

Key features:
```perl
# Main helper
$c->inertia('ComponentName', { props });

# Shared data
$c->inertia_share(key => value);

# Version management
$app->inertia_version(sub { ... });
```

### Phase 2: Frontend Setup with Svelte (Priority: High)

#### 2.1 Initialize Node.js Project
`client/package.json`:
```json
{
  "name": "inertiatest-client",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "devDependencies": {
    "@sveltejs/vite-plugin-svelte": "^3.0.0",
    "svelte": "^4.0.0",
    "vite": "^5.0.0"
  },
  "dependencies": {
    "@inertiajs/svelte": "^1.0.0"
  }
}
```

#### 2.2 Configure Vite
`client/vite.config.js`:
- Set up Svelte plugin
- Configure build output to `public/dist`
- Set up manifest generation for versioning
- Configure dev server proxy to Mojolicious

#### 2.3 Create Inertia App Entry Point
`client/src/app.js`:
```javascript
import { createInertiaApp } from '@inertiajs/svelte'

createInertiaApp({
  resolve: name => import(`./Pages/${name}.svelte`),
  setup({ el, App, props }) {
    new App({ target: el, props })
  },
})
```

#### 2.4 Create Initial Svelte Components
- `Pages/Home.svelte` - Landing page
- `Pages/About.svelte` - About page
- `Pages/Users/Index.svelte` - User list
- `Pages/Users/Show.svelte` - User details

### Phase 3: Integration and Testing (Priority: High)

#### 3.1 Create Inertia Root Template
`templates/inertia/app.html.ep`:
```html
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>InertiaTest</title>
    <link rel="stylesheet" href="/dist/app.css">
</head>
<body>
    <div id="app" data-page="<%= inertia_page_json %>"></div>
    <script type="module" src="/dist/app.js"></script>
</body>
</html>
```

#### 3.2 Implement Asset Version Management
`lib/Mojolicious/Plugin/Inertia/AssetVersion.pm`:
- Read version from Vite manifest
- Fallback to file hash strategy
- Cache version for performance

#### 3.3 Create Example Controllers
`lib/InertiaTest/Controller/Example.pm`:
- Home page action
- About page action
- Form handling example
- Validation error example

`lib/InertiaTest/Controller/Users.pm`:
- Index (list users)
- Show (display user)
- Create (new user form)
- Store (save user)
- Edit (edit form)
- Update (save changes)
- Delete (remove user)

#### 3.4 Write Tests
`t/basic.t`:
- Test plugin loading
- Test helper registration
- Test configuration

`t/inertia.t`:
- Test Inertia request detection
- Test JSON response format
- Test version checking
- Test shared data
- Test partial reloads

### Phase 4: Advanced Features (Priority: Medium)

#### 4.1 Implement Partial Reloads
- Detect `X-Inertia-Partial-Data` header
- Filter props based on request
- Lazy evaluation support

#### 4.2 Add Validation Integration
- Transform Mojolicious validation errors
- Format for Inertia error bags
- Flash message support

#### 4.3 Enhance Shared Data System
- Global shared props
- Per-request shared props
- Lazy evaluation for expensive data

#### 4.4 Create Development Tools
`script/setup.sh`:
```bash
#!/bin/bash
# Install Perl dependencies
carton install

# Install Node dependencies
cd client && npm install

# Build initial assets
npm run build
```

`script/dev.sh`:
```bash
#!/bin/bash
# Start Vite dev server in background
cd client && npm run dev &

# Start Mojolicious in development mode
carton exec -- morbo app.pl
```

### Phase 5: Documentation and Examples (Priority: Low)

#### 5.1 Create Documentation
- README.md with installation instructions
- API documentation for all helpers
- Configuration guide
- Migration guide from other frameworks

#### 5.2 Build Example Applications
- Todo list application
- Blog with comments
- User management system

#### 5.3 Create Tutorial
- Step-by-step guide
- Best practices
- Common patterns

## Implementation Order

1. **Week 1: Foundation**
   - Set up project structure
   - Implement basic plugin with core helpers
   - Create minimal test application
   - Write basic tests

2. **Week 2: Frontend Integration**
   - Set up Svelte with Vite
   - Create root template
   - Implement asset versioning
   - Build example components

3. **Week 3: Full Integration**
   - Complete example controllers
   - Implement shared data system
   - Add validation support
   - Write comprehensive tests

4. **Week 4: Polish and Advanced Features**
   - Implement partial reloads
   - Add lazy evaluation
   - Create development scripts
   - Write documentation

## Key Technical Decisions

### 1. Helper-Based API
Following Mojolicious conventions, the plugin uses helpers as the primary API:
- `$c->inertia()` - Main rendering helper
- `$c->inertia_share()` - Shared data helper
- Natural for Mojolicious developers

### 2. Hook-Based Request Detection
Using `before_dispatch` hook for:
- Header detection
- Version checking
- Request context setup

### 3. Asset Version Strategy
Multiple strategies supported:
- Vite manifest (primary)
- File hash (fallback)
- Custom callback

### 4. Frontend Build Tool
Using Vite because:
- Fast development builds
- Built-in manifest generation
- Excellent Svelte support
- Simple configuration

### 5. Testing Approach
- Unit tests for plugin components
- Integration tests with Test::Mojo
- Frontend component testing with Vitest

## Success Criteria

1. **Core Functionality**
   - ✅ Inertia protocol fully implemented
   - ✅ Seamless Mojolicious integration
   - ✅ Svelte components rendering correctly
   - ✅ Asset versioning working

2. **Developer Experience**
   - ✅ Simple, intuitive API
   - ✅ Clear error messages
   - ✅ Good documentation
   - ✅ Fast development workflow

3. **Performance**
   - ✅ Efficient JSON serialization
   - ✅ Proper caching
   - ✅ Minimal overhead
   - ✅ Lazy evaluation support

4. **Testing**
   - ✅ >80% code coverage
   - ✅ All core features tested
   - ✅ Example app working

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| JSON serialization complexity | High | Use Mojo::JSON with custom TO_JSON methods |
| Asset version synchronization | Medium | Multiple fallback strategies |
| Svelte/Vite integration issues | Medium | Use proven configuration patterns |
| Performance with large datasets | Low | Implement lazy evaluation early |

## Next Steps

1. Review and approve this plan
2. Set up development environment
3. Begin Phase 1 implementation
4. Create initial git repository
5. Set up CI/CD pipeline

## Notes

- The plugin should be designed for eventual CPAN release
- Consider namespace (Mojolicious::Plugin::Inertia vs MojoX::Inertia)
- Maintain compatibility with Mojolicious 9.0+
- Follow Mojolicious best practices and conventions
- Keep the implementation simple and non-magical