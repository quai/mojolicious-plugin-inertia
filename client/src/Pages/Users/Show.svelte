<script>
  import Layout from '../../Shared/Layout.svelte'
  import { router } from '@inertiajs/svelte'
  
  export let user
  export let can = {}
  
  function deleteUser() {
    if (confirm(`Are you sure you want to delete ${user.name}?`)) {
      router.delete(`/users/${user.id}`, {
        onSuccess: () => {
          router.visit('/users')
        }
      })
    }
  }
</script>

<Layout>
  <div class="d-flex justify-content-between align-items-center mb-3">
    <h1>User Details</h1>
    <div class="d-flex gap-2">
      {#if can.edit}
        <a href="/users/{user.id}/edit" class="btn btn-success">Edit User</a>
      {/if}
      {#if can.delete}
        <button type="button" class="btn btn-danger" on:click={deleteUser}>
          Delete User
        </button>
      {/if}
    </div>
  </div>
  
  <div class="card">
    <div class="card-header">
      <h2 class="card-title mb-0">{user.name}</h2>
    </div>
    
    <div class="card-body">
      <div class="row">
        <div class="col-md-6">
          <table class="table table-borderless">
            <tr>
              <th width="30%">ID:</th>
              <td>{user.id}</td>
            </tr>
            <tr>
              <th>Name:</th>
              <td>{user.name}</td>
            </tr>
            <tr>
              <th>Email:</th>
              <td>
                <a href="mailto:{user.email}" class="text-decoration-none">
                  {user.email}
                </a>
              </td>
            </tr>
            <tr>
              <th>Created:</th>
              <td>{new Date(user.created_at * 1000).toLocaleString()}</td>
            </tr>
            {#if user.updated_at && user.updated_at !== user.created_at}
              <tr>
                <th>Last Updated:</th>
                <td>{new Date(user.updated_at * 1000).toLocaleString()}</td>
              </tr>
            {/if}
          </table>
        </div>
        
        <div class="col-md-6">
          {#if user.bio}
            <h4>Biography</h4>
            <p>{user.bio}</p>
          {:else}
            <div class="text-muted">
              <em>No biography provided</em>
            </div>
          {/if}
        </div>
      </div>
    </div>
  </div>
  
  <!-- Navigation -->
  <div class="d-flex justify-content-between mt-3">
    <a href="/users" class="btn btn-primary">← Back to Users</a>
    
    <div class="d-flex gap-2">
      {#if can.edit}
        <a href="/users/{user.id}/edit" class="btn btn-success">Edit</a>
      {/if}
      
      <!-- Example of partial reload -->
      <button 
        type="button" 
        class="btn btn-info"
        on:click={() => router.reload({ only: ['user'] })}
      >
        Refresh Data
      </button>
    </div>
  </div>
</Layout>

<style>
  .gap-2 > * + * {
    margin-left: 0.5rem;
  }
  
  .row {
    display: flex;
    flex-wrap: wrap;
  }
  
  .col-md-6 {
    flex: 0 0 50%;
    max-width: 50%;
    padding: 0 15px;
  }
  
  @media (max-width: 768px) {
    .col-md-6 {
      flex: 0 0 100%;
      max-width: 100%;
    }
  }
</style>