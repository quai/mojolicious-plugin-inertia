<script>
  import { page } from '@inertiajs/svelte'
  
  $: currentPath = $page.url
  
  function isActive(path) {
    if (path === '/') {
      return currentPath === '/'
    }
    return currentPath.startsWith(path)
  }
</script>

<div class="container">
  <!-- Navigation -->
  <nav>
    <a href="/" class:active={isActive('/')}>🏠 Home</a>
    <a href="/about" class:active={isActive('/about')}>ℹ️ About</a>
    <a href="/users" class:active={isActive('/users')}>👥 Users</a>
    <a href="/forms" class:active={isActive('/forms')}>📝 Forms</a>
  </nav>
  
  <!-- Flash Messages -->
  {#if $page.props.flash && Object.keys($page.props.flash).length > 0}
    {#each Object.entries($page.props.flash) as [type, message]}
      <div class="alert alert-{type}">
        {message}
      </div>
    {/each}
  {/if}
  
  <!-- Auth Info (if available) -->
  {#if $page.props.auth && $page.props.auth.user}
    <div class="alert alert-info">
      <strong>Logged in as:</strong> {$page.props.auth.user.name || $page.props.auth.user.email}
    </div>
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
  .active {
    background-color: rgba(0, 123, 255, 0.1) !important;
    font-weight: 600;
  }
</style>