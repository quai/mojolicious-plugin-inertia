<script>
  import Layout from '../../Shared/Layout.svelte'
  import { useForm } from '@inertiajs/svelte'
  
  export let user
  
  let form = useForm({
    name: user.name,
    email: user.email,
    bio: user.bio
  })
  
  function submit() {
    $form.put(`/users/${user.id}`)
  }
</script>

<Layout>
  <div class="d-flex justify-content-between align-items-center mb-3">
    <h1>Edit User</h1>
    <a href="/users/{user.id}" class="btn btn-info">View User</a>
  </div>
  
  <div class="card">
    <div class="card-header">
      <h3 class="card-title mb-0">Editing: {user.name}</h3>
    </div>
    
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
          <a href="/users/{user.id}" class="btn btn-secondary">← Cancel</a>
          
          <button 
            type="submit" 
            class="btn btn-success"
            disabled={$form.processing}
          >
            {$form.processing ? 'Saving...' : 'Save Changes'}
          </button>
        </div>
      </form>
      
      <div class="mt-4">
        <small class="text-muted">
          <span class="text-danger">*</span> Required fields
        </small>
      </div>
      
      <!-- User history -->
      <div class="mt-4 pt-4" style="border-top: 1px solid #e9ecef;">
        <h5>User Information</h5>
        <small class="text-muted">
          Created: {new Date(user.created_at * 1000).toLocaleString()}<br>
          {#if user.updated_at !== user.created_at}
            Last Updated: {new Date(user.updated_at * 1000).toLocaleString()}
          {/if}
        </small>
      </div>
    </div>
  </div>
</Layout>