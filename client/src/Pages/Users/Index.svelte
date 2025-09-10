<script>
  import Layout from '../../Shared/Layout.svelte'
  import { router } from '@inertiajs/svelte'
  
  export let users = []
  export let can = {}
  
  function deleteUser(user) {
    if (confirm(`Are you sure you want to delete ${user.name}?`)) {
      router.delete(`/users/${user.id}`, {
        onSuccess: () => {
          // Success handled by flash message
        }
      })
    }
  }
</script>

<Layout>
  <div class="d-flex justify-content-between align-items-center mb-3">
    <h1>Users</h1>
    {#if can.create}
      <a href="/users/create" class="btn btn-primary">Add New User</a>
    {/if}
  </div>
  
  {#if users.length === 0}
    <div class="card">
      <div class="card-body text-center">
        <h3>No users found</h3>
        <p>There are no users in the system yet.</p>
        {#if can.create}
          <a href="/users/create" class="btn btn-primary">Create First User</a>
        {/if}
      </div>
    </div>
  {:else}
    <div class="card">
      <div class="table-responsive">
        <table class="table">
          <thead>
            <tr>
              <th>ID</th>
              <th>Name</th>
              <th>Email</th>
              <th>Created</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {#each users as user (user.id)}
              <tr>
                <td>{user.id}</td>
                <td>
                  <a href="/users/{user.id}" class="text-decoration-none">
                    <strong>{user.name}</strong>
                  </a>
                </td>
                <td>{user.email}</td>
                <td>{new Date(user.created_at * 1000).toLocaleDateString()}</td>
                <td>
                  <div class="d-flex gap-2">
                    <a href="/users/{user.id}" class="btn btn-sm btn-primary">View</a>
                    {#if can.edit}
                      <a href="/users/{user.id}/edit" class="btn btn-sm btn-success">Edit</a>
                    {/if}
                    {#if can.delete}
                      <button 
                        type="button" 
                        class="btn btn-sm btn-danger"
                        on:click={() => deleteUser(user)}
                      >
                        Delete
                      </button>
                    {/if}
                  </div>
                </td>
              </tr>
            {/each}
          </tbody>
        </table>
      </div>
    </div>
  {/if}
  
  <div class="mt-3">
    <small class="text-muted">
      Showing {users.length} user{users.length !== 1 ? 's' : ''}
    </small>
  </div>
</Layout>

<style>
  .gap-2 > * + * {
    margin-left: 0.5rem;
  }
</style>