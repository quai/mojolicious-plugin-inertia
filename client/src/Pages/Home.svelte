<script>
  import Layout from '../Shared/Layout.svelte'
  
  export let title = 'Welcome'
  export let time
</script>

<Layout>
  <div class="card">
    <div class="card-header">
      <h1 class="card-title">{title}</h1>
    </div>
    
    <div class="card-body">
      <p>Welcome to InertiaTest! This is a demonstration of InertiaJS working with Mojolicious and Svelte.</p>
      
      <h2>What is this?</h2>
      <ul>
        <li><strong>Backend:</strong> Mojolicious (Perl web framework)</li>
        <li><strong>Frontend:</strong> Svelte (JavaScript framework)</li>
        <li><strong>Bridge:</strong> InertiaJS (SPA without API)</li>
      </ul>
      
      <h2>Features Demonstrated</h2>
      <ul>
        <li>Server-side routing with client-side navigation</li>
        <li>Component-based frontend development</li>
        <li>Shared data across all pages</li>
        <li>Form handling and validation</li>
        <li>Flash messages</li>
        <li>Asset versioning</li>
      </ul>
      
      <div class="alert alert-info">
        <strong>Server Time:</strong> {new Date(time * 1000).toLocaleString()}
      </div>
      
      <div class="d-flex justify-content-between">
        <a href="/about" class="btn btn-primary">Learn More</a>
        <a href="/users" class="btn btn-success">View Users</a>
      </div>
    </div>
  </div>
</Layout>