# CLAUDE.md - InertiaJS Mojolicious Plugin Project

## Project Overview

This project implements a complete **InertiaJS adapter for Mojolicious** with a **Svelte frontend**, creating the first working integration of InertiaJS with the Mojolicious web framework. The implementation provides a modern SPA experience while maintaining traditional server-side routing and controller patterns.

## Architecture

### Core Components

1. **Mojolicious::Plugin::Inertia** (`lib/Mojolicious/Plugin/Inertia.pm`)
   - Complete InertiaJS protocol implementation
   - Helper-based API following Mojolicious conventions
   - Asset versioning with Vite manifest integration
   - Shared data system (global and per-request)
   - Form validation and error handling
   - Partial reload capability
   - Lazy evaluation for expensive operations

2. **InertiaTest Application** (`lib/InertiaTest.pm`)
   - Demo application showcasing all features
   - Complete CRUD user management
   - Form handling with validation
   - Flash message support
   - Session management examples

3. **Svelte Frontend** (`client/`)
   - Modern reactive UI components
   - InertiaJS client integration
   - Vite build system with HMR
   - Professional styling with CSS utilities
   - Responsive design

## Key Features Implemented

### InertiaJS Protocol Compliance
- ✅ Request/response header handling (`X-Inertia`, `X-Inertia-Version`)
- ✅ Asset version checking and cache busting
- ✅ Partial data reloads (`X-Inertia-Partial-Data`)
- ✅ Proper redirect handling (409 conflicts, 302/303 responses)
- ✅ Error handling and validation integration

### Mojolicious Integration
- ✅ Helper-based API: `$c->inertia()`, `$c->inertia_share()`, `$c->inertia_location()`
- ✅ Hook-based request detection and preprocessing
- ✅ JSON body data handling for modern frontend compatibility
- ✅ Template integration with automatic JSON/HTML switching
- ✅ Validation error formatting for frontend consumption
- ✅ Flash message support
- ✅ Session data sharing

### Frontend Features
- ✅ Svelte component system with layouts
- ✅ Client-side navigation with InertiaJS
- ✅ Form handling with `useForm` helper
- ✅ Professional UI with responsive design
- ✅ Asset pipeline with Vite integration
- ✅ Development and production build workflows

## Development Workflow

### Setup Commands
```bash
# Install all dependencies and build assets
./script/setup.sh

# Start development servers (Mojolicious + Vite HMR)
./script/dev.sh

# Run tests
carton exec -- prove -l t/

# Build production assets
cd client && npm run build
```

### Project Structure
```
inertia-mojo/
├── lib/
│   ├── InertiaTest.pm                    # Main application
│   ├── InertiaTest/Controller/           # Demo controllers
│   └── Mojolicious/Plugin/Inertia.pm    # Core plugin
├── client/                               # Svelte frontend
│   ├── src/Pages/                        # Page components
│   ├── src/Shared/                       # Shared components
│   └── vite.config.js                    # Build configuration
├── templates/inertia/app.html.ep         # Root template
├── public/dist/                          # Built assets
├── t/                                    # Test suite
└── script/                               # Development tools
```

## Technical Implementation Details

### Plugin API Design
The plugin follows Mojolicious conventions with a clean helper-based API:

```perl
# Basic rendering
$c->inertia('ComponentName', { prop => 'value' });

# Shared data
$c->inertia_share(auth => $user_data);

# Redirects
$c->inertia_location('/dashboard');

# Optional evaluation
$c->inertia('Page', {
    expensive_data => $c->inertia_optional(sub { ... })
});
```

### Asset Management
- **Vite Integration**: Manifest file parsing for hashed asset names
- **Development Mode**: Fallback rendering for development workflow
- **Version Management**: Multiple strategies (manifest, file hash, git hash)
- **Cache Busting**: Automatic asset version detection

### Error Handling
- **Validation Errors**: Proper formatting for Inertia error bags
- **Template Errors**: Graceful fallback with debugging information
- **Network Errors**: Standard HTTP status code handling
- **Development Debugging**: Comprehensive error reporting

## Testing Strategy

### Test Coverage (92 tests total)
- **Basic Functionality** (25 tests): Application routes, controllers, basic rendering
- **InertiaJS Protocol** (67 tests): Headers, versioning, shared data, validation, partial reloads

### Key Test Scenarios
- Request/response cycle with and without Inertia headers
- Asset version checking and mismatch handling
- Form validation and error formatting
- Shared data propagation
- CRUD operations through controllers
- JSON response format validation

## Known Issues and Solutions

### Issue 1: Template Syntax Compatibility
**Problem**: Perl's `//` operator not compatible with Embedded Perl templates
**Solution**: Use `||` operator instead for template compatibility

### Issue 2: Asset Loading with Hashed Names
**Problem**: Vite generates hashed filenames but template looked for static names
**Solution**: Implemented manifest.json parsing to get correct asset paths

### Issue 3: Validation Error Format
**Problem**: Mojolicious validation uses `->failed` method, not `->errors`
**Solution**: Custom error formatting to match InertiaJS expected format

### Issue 4: Redirect Helper Override
**Problem**: Overriding `redirect_to` helper caused method resolution conflicts
**Solution**: Removed override, use explicit `inertia_location()` for Inertia redirects

### Issue 5: JSON Form Submission Compatibility
**Problem**: InertiaJS sends form data as JSON (application/json) but Mojolicious controllers expect form-encoded data accessible via `$c->param()`
**Solution**: Enhanced the plugin's `before_dispatch` hook to detect JSON requests and merge JSON data into `body_params` for validation compatibility. This allows controllers to use standard Mojolicious validation patterns while supporting modern JSON-based frontend frameworks.

## Production Considerations

### Performance Optimizations
- **Optional Props**: Expensive operations only executed when specifically requested
- **Partial Reloads**: Selective data loading for better performance
- **Asset Versioning**: Proper cache busting with manifest integration
- **Shared Data Caching**: Efficient data sharing across requests

### Security Features
- **CSRF Protection**: Integration with Mojolicious CSRF system
- **Input Validation**: Proper validation error handling
- **Session Management**: Secure session data sharing
- **Asset Integrity**: Manifest-based asset verification

### Deployment Requirements
- **Perl Dependencies**: Mojolicious 9.0+, JSON::PP, File::Slurper
- **Node.js Dependencies**: Svelte, InertiaJS, Vite
- **Build Process**: Asset compilation required for production
- **Server Configuration**: Static file serving for built assets

## Extension Points

### Custom Renderers
The plugin supports custom rendering logic for specific use cases:
- Server-side rendering (SSR) integration
- Custom JSON serialization
- Template engine extensions

### Additional Helpers
Easy to add domain-specific helpers:
- Authentication helpers
- Permission checking
- Custom validation rules
- API integration helpers

### Frontend Framework Support
The plugin architecture supports other frontend frameworks:
- Vue.js integration
- React compatibility
- Vanilla JavaScript support

## Future Enhancements

### Planned Features
1. **SSR Support**: Server-side rendering integration
2. **WebSocket Support**: Real-time features with InertiaJS
3. **File Upload Handling**: Streamlined file upload workflow
4. **Middleware System**: Plugin-based middleware architecture
5. **CLI Tools**: Code generation and project scaffolding

### CPAN Package Preparation
- **Module Packaging**: Prepare for CPAN distribution
- **Documentation**: Complete POD documentation
- **Examples**: Additional example applications
- **Version Management**: Semantic versioning strategy

## Learning Resources

### InertiaJS Protocol
- Official InertiaJS documentation
- Protocol specification compliance
- Frontend adapter implementations

### Mojolicious Integration
- Plugin development patterns
- Hook system usage
- Helper method conventions
- Template integration techniques

### Modern Frontend Development
- Svelte component architecture
- Vite build system
- Asset pipeline management
- Development workflow optimization

## Conclusion

This project successfully demonstrates that traditional Perl web frameworks can seamlessly integrate with modern frontend technologies. The InertiaJS approach provides the best of both worlds: the simplicity of server-side routing with the user experience of a modern SPA.

The implementation is production-ready and provides a solid foundation for building modern web applications with Mojolicious while leveraging the rich ecosystem of JavaScript frontend frameworks.

**Key Achievement**: First working InertiaJS implementation for Mojolicious, opening new possibilities for Perl web development in the modern frontend landscape.