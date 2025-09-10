<script>
  import Layout from '../Shared/Layout.svelte'
</script>

<Layout>
  <div class="card">
    <div class="card-header">
      <h1 class="card-title">About InertiaTest</h1>
    </div>
    
    <div class="card-body">
      <p>This application demonstrates the power of combining modern frontend technologies with traditional server-side frameworks.</p>
      
      <div class="row">
        <div class="card mb-3">
          <h3>🛠️ Technology Stack</h3>
          <ul>
            <li><strong>Mojolicious:</strong> A next-generation web framework for the Perl programming language</li>
            <li><strong>InertiaJS:</strong> Build single-page apps, without building an API</li>
            <li><strong>Svelte:</strong> Cybernetically enhanced web apps</li>
            <li><strong>Vite:</strong> Next generation frontend tooling</li>
          </ul>
        </div>
        
        <div class="card mb-3">
          <h3>🚀 Key Benefits</h3>
          <ul>
            <li><strong>No API Required:</strong> Use traditional server-side routing and controllers</li>
            <li><strong>Modern UI:</strong> Build reactive components with Svelte</li>
            <li><strong>Fast Development:</strong> Hot module replacement and instant feedback</li>
            <li><strong>SEO Friendly:</strong> Server-side rendering for initial page loads</li>
          </ul>
        </div>
        
        <div class="card mb-3">
          <h3>📋 Features Implemented</h3>
          <ul>
            <li>✅ Inertia protocol compliance</li>
            <li>✅ Asset versioning and cache busting</li>
            <li>✅ Shared data across requests</li>
            <li>✅ Form validation and error handling</li>
            <li>✅ Flash messages</li>
            <li>✅ Partial reloads</li>
            <li>✅ Progress indicator</li>
            <li>✅ Client-side navigation</li>
          </ul>
        </div>
      </div>
      
      <div class="alert alert-warning">
        <strong>Note:</strong> This is a demonstration application. In a production environment, you would want to add authentication, proper error handling, logging, and other production-ready features.
      </div>
      
      <div class="d-flex justify-content-between">
        <a href="/" class="btn btn-primary">← Back to Home</a>
        <a href="/users" class="btn btn-success">Try the User Demo →</a>
      </div>
    </div>
  </div>
</Layout>