<script>
  import Layout from '../../Shared/Layout.svelte'
  import { useForm } from '@inertiajs/svelte'
  
  let form = useForm({
    email: '',
    password: ''
  })
  
  function submit() {
    $form.post('/login')
  }
</script>

<Layout>
  <div class="row justify-content-center">
    <div class="col-md-6 col-lg-4">
      <div class="card">
        <div class="card-header">
          <h1 class="card-title">Login</h1>
        </div>
        
        <div class="card-body">
          <form on:submit|preventDefault={submit}>
            <div class="form-group">
              <label for="email" class="form-label">Email</label>
              <input 
                type="email" 
                id="email"
                class="form-control"
                class:is-invalid={$form.errors.email}
                bind:value={$form.email}
                disabled={$form.processing}
                placeholder="demo@example.com"
              />
              {#if $form.errors.email}
                <div class="invalid-feedback">{$form.errors.email}</div>
              {/if}
            </div>
            
            <div class="form-group">
              <label for="password" class="form-label">Password</label>
              <input 
                type="password" 
                id="password"
                class="form-control"
                class:is-invalid={$form.errors.password}
                bind:value={$form.password}
                disabled={$form.processing}
                placeholder="password"
              />
              {#if $form.errors.password}
                <div class="invalid-feedback">{$form.errors.password}</div>
              {/if}
            </div>
            
            <div class="d-flex justify-content-between align-items-center">
              <a href="/" class="btn btn-secondary">← Back to Home</a>
              
              <button 
                type="submit" 
                class="btn btn-primary"
                disabled={$form.processing}
              >
                {$form.processing ? 'Logging in...' : 'Login'}
              </button>
            </div>
          </form>
          
          <!-- Demo credentials info -->
          <div class="mt-4 p-3" style="background: #f8f9fa; border-radius: 4px;">
            <small class="text-muted">
              <strong>Demo Credentials:</strong><br>
              Email: demo@example.com<br>
              Password: password
            </small>
          </div>
        </div>
      </div>
    </div>
  </div>
</Layout>