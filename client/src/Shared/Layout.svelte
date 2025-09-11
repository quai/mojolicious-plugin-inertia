<script>
  import { page } from '@inertiajs/svelte'
  import { router } from '@inertiajs/svelte'
  
  $: currentPath = $page.url
  $: user = $page.props.auth?.user
  
  function isActive(path) {
    if (path === '/') {
      return currentPath === '/'
    }
    return currentPath.startsWith(path)
  }
  
  function logout() {
    router.post('/logout')
  }
</script>

<div class="container">
  <!-- Navigation -->
  <nav>
    <div class="nav-left">
      <a href="/" class:active={isActive('/')}>🏠 Home</a>
      <a href="/about" class:active={isActive('/about')}>ℹ️ About</a>
      <a href="/users" class:active={isActive('/users')}>👥 Users</a>
      <a href="/forms" class:active={isActive('/forms')}>📝 Forms</a>
    </div>
    
    <div class="nav-right">
      {#if user}
        <span class="user-info">👋 {user.name || user.email}</span>
        <button class="nav-logout" on:click={logout}>🚪 Logout</button>
      {:else}
        <a href="/login" class:active={isActive('/login')}>🔑 Login</a>
      {/if}
    </div>
  </nav>
  
  <!-- Flash Messages -->
  {#if $page.props.flash && Object.keys($page.props.flash).length > 0}
    {#each Object.entries($page.props.flash) as [type, message]}
      <div class="alert alert-{type}">
        {message}
      </div>
    {/each}
  {/if}
  
  
  <!-- Page Content -->
  <main>
    <slot />
  </main>
  
  <!-- Footer -->
  <footer style="margin-top: 2rem; padding: 1rem; border-top: 1px solid #e9ecef; color: #6c757d; font-size: 0.875rem;">
    <div class="text-center">
      InertiaTest - Mojolicious + Svelte + InertiaJS Demo
    </div>
  </footer>
</div>

<style>
  nav {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 1rem;
  }
  
  .nav-left {
    display: flex;
    gap: 1rem;
  }
  
  .nav-right {
    display: flex;
    align-items: center;
    gap: 1rem;
  }
  
  .user-info {
    color: #6c757d;
    font-size: 0.9rem;
  }
  
  .nav-logout {
    background: none;
    border: none;
    color: inherit;
    cursor: pointer;
    text-decoration: none;
    font: inherit;
    padding: 0;
    transition: all 0.2s;
  }
  
  .nav-logout:hover {
    color: #dc3545;
  }
  
  .active {
    background-color: rgba(0, 123, 255, 0.1) !important;
    font-weight: 600;
  }
</style>