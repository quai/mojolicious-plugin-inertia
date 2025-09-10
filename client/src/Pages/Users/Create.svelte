<script>
  import Layout from '../../Shared/Layout.svelte'
  import { useForm } from '@inertiajs/svelte'
  
  let form = useForm({
    name: '',
    email: '',
    bio: ''
  })
  
  function submit() {
    $form.post('/users')
  }
</script>

<Layout>
  <div class="d-flex justify-content-between align-items-center mb-3">
    <h1>Create New User</h1>
  </div>
  
  <div class="card">
    <div class="card-body">
      <form on:submit|preventDefault={submit}>
        <div class="form-group">
          <label for="name" class="form-label">Name <span class="text-danger">*</span></label>
          <input 
            type="text" 
            id="name"
            class="form-control"
            class:is-invalid={$form.errors.name}
            bind:value={$form.data.name}
            disabled={$form.processing}
            placeholder="Enter full name"
          />
          {#if $form.errors.name}
            <div class="invalid-feedback">{$form.errors.name}</div>
          {/if}
        </div>
        
        <div class="form-group">
          <label for="email" class="form-label">Email <span class="text-danger">*</span></label>
          <input 
            type="email" 
            id="email"
            class="form-control"
            class:is-invalid={$form.errors.email}
            bind:value={$form.data.email}
            disabled={$form.processing}
            placeholder="Enter email address"
          />
          {#if $form.errors.email}
            <div class="invalid-feedback">{$form.errors.email}</div>
          {/if}
        </div>
        
        <div class="form-group">
          <label for="bio" class="form-label">Biography</label>
          <textarea 
            id="bio"
            class="form-control"
            class:is-invalid={$form.errors.bio}
            rows="4"
            bind:value={$form.data.bio}
            disabled={$form.processing}
            placeholder="Tell us about this user..."
          ></textarea>
          {#if $form.errors.bio}
            <div class="invalid-feedback">{$form.errors.bio}</div>
          {/if}
        </div>
        
        <div class="d-flex justify-content-between">
          <a href="/users" class="btn btn-secondary">← Cancel</a>
          
          <button 
            type="submit" 
            class="btn btn-primary"
            disabled={$form.processing}
          >
            {$form.processing ? 'Creating...' : 'Create User'}
          </button>
        </div>
      </form>
      
      <div class="mt-4">
        <small class="text-muted">
          <span class="text-danger">*</span> Required fields
        </small>
      </div>
    </div>
  </div>
</Layout>