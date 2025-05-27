<script setup lang="ts">
import { RouterView } from 'vue-router'
</script>

<template>
  <div id="app">
    <header class="app-header">
      <div class="header-content">
        <h1 class="pizza-logo">🍕 PizzaCorp</h1>
        <nav class="main-nav">
          <router-link to="/" class="nav-link">Browse Pizzas</router-link>
          <router-link to="/cart" class="nav-link">Cart</router-link>
          <router-link to="/orders" class="nav-link">My Orders</router-link>
        </nav>
      </div>
    </header>
    
    <main class="app-main">
      <RouterView />
    </main>
    
    <footer class="app-footer">
      <p>&copy; 2025 PizzaCorp - Delivering happiness, one slice at a time!</p>
    </footer>
  </div>
</template>

<style scoped>
.app-header {
  background: linear-gradient(135deg, #ff6b35, #f7931e);
  color: white;
  padding: 1rem 0;
  box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
}

.header-content {
  max-width: 1200px;
  margin: 0 auto;
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 0 2rem;
}

.pizza-logo {
  font-size: 2rem;
  font-weight: bold;
  margin: 0;
  display: flex;
  align-items: center;
  gap: 0.5rem;
}

.main-nav {
  display: flex;
  gap: 2rem;
}

.nav-link {
  color: white;
  text-decoration: none;
  font-weight: 500;
  padding: 0.5rem 1rem;
  border-radius: 25px;
  transition: all 0.3s ease;
}

.nav-link:hover,
.nav-link.router-link-active {
  background-color: rgba(255, 255, 255, 0.2);
  transform: translateY(-2px);
}

.app-main {
  min-height: calc(100vh - 200px);
  max-width: 1200px;
  margin: 0 auto;
  padding: 2rem;
}

.app-footer {
  background-color: #333;
  color: white;
  text-align: center;
  padding: 1rem;
  margin-top: 2rem;
}

@media (max-width: 768px) {
  .header-content {
    flex-direction: column;
    gap: 1rem;
    padding: 0 1rem;
  }
  
  .pizza-logo {
    font-size: 1.5rem;
  }
  
  .main-nav {
    gap: 1rem;
  }
  
  .app-main {
    padding: 1rem;
  }
}
</style>
