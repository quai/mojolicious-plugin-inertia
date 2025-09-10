<script>
  import Layout from '../Shared/Layout.svelte'
  import { useForm } from '@inertiajs/svelte'
  
  let form = useForm({
    name: '',
    email: '',
    subject: '',
    message: ''
  })
  
  function submit() {
    $form.post('/forms/contact', {
      onSuccess: () => {
        $form.reset()
      }
    })
  }
</script>

<Layout>
  <div class="card">
    <div class="card-header">
      <h1 class="card-title">Contact Form Demo</h1>
    </div>
    
    <div class="card-body">
      <p>This form demonstrates InertiaJS form handling, validation, and flash messages.</p>
      
      <form on:submit|preventDefault={submit}>
        <div class="form-group">
          <label for="name" class="form-label">Name</label>
          <input 
            type="text" 
            id="name"
            class="form-control"
            class:is-invalid={$form.errors.name}
            bind:value={$form.data.name}
            disabled={$form.processing}
          />
          {#if $form.errors.name}
            <div class="invalid-feedback">{$form.errors.name}</div>
          {/if}
        </div>
        
        <div class="form-group">
          <label for="email" class="form-label">Email</label>
          <input 
            type="email" 
            id="email"
            class="form-control"
            class:is-invalid={$form.errors.email}
            bind:value={$form.data.email}
            disabled={$form.processing}
          />
          {#if $form.errors.email}
            <div class="invalid-feedback">{$form.errors.email}</div>
          {/if}
        </div>
        
        <div class="form-group">
          <label for="subject" class="form-label">Subject</label>
          <input 
            type="text" 
            id="subject"
            class="form-control"
            class:is-invalid={$form.errors.subject}
            bind:value={$form.data.subject}
            disabled={$form.processing}
          />
          {#if $form.errors.subject}
            <div class="invalid-feedback">{$form.errors.subject}</div>
          {/if}
        </div>
        
        <div class="form-group">
          <label for="message" class="form-label">Message</label>
          <textarea 
            id="message"
            class="form-control"
            class:is-invalid={$form.errors.message}
            rows="5"
            bind:value={$form.data.message}
            disabled={$form.processing}
          ></textarea>
          {#if $form.errors.message}
            <div class="invalid-feedback">{$form.errors.message}</div>
          {/if}
        </div>
        
        <div class="d-flex justify-content-between">
          <a href="/" class="btn btn-secondary">← Back to Home</a>
          
          <button 
            type="submit" 
            class="btn btn-primary"
            disabled={$form.processing}
          >
            {$form.processing ? 'Sending...' : 'Send Message'}
          </button>
        </div>
      </form>
      
      <!-- Demo of form state -->
      <div class="mt-4">
        <details>
          <summary class="text-muted">Debug: Form State</summary>
          <pre class="mt-2 p-2" style="background: #f8f9fa; border-radius: 4px; font-size: 0.875rem;">{JSON.stringify($form, null, 2)}</pre>
        </details>
      </div>
    </div>
  </div>
</Layout>