<template>
  <div class="pizza-browse">
    <div class="hero-section">
      <h1>🍕 Fresh, Hot & Delicious Pizzas</h1>
      <p>Choose from our amazing selection of handcrafted pizzas</p>
      <p class="pricing-note">💡 Medium and Large sizes are +$5.00</p>
    </div>

    <div v-if="loading" class="loading">
      <div class="spinner"></div>
      <p>Loading delicious pizzas...</p>
    </div>

    <div v-else-if="error" class="error">
      <p>❌ {{ error }}</p>
      <button @click="fetchPizzas" class="retry-button">Try Again</button>
    </div>

    <div v-else class="pizzas-grid">
      <div
        v-for="pizza in pizzas"
        :key="pizza.id || pizza._id"
        class="pizza-card"
      >
        <div class="pizza-image">
          <img :src="pizza.image_url" :alt="pizza.name" />
        </div>
        
        <div class="pizza-info">
          <h3>{{ pizza.name }}</h3>
          <p class="description">{{ pizza.description }}</p>
          
          <div class="ingredients">
            <span class="ingredient" v-for="ingredient in pizza.ingredients" :key="ingredient">
              {{ ingredient }}
            </span>
          </div>
            <div class="pizza-actions">
            <div class="price">${{ getPriceForSize(pizza, selectedSizes[pizza.id || pizza._id!] || pizza.size_options[0]).toFixed(2) }}</div>
              <div class="size-options">
              <label>Size:</label>
              <select v-model="selectedSizes[pizza.id || pizza._id!]" class="size-select">
                <option v-for="size in pizza.size_options" :key="size" :value="size">
                  {{ size }} {{ (size === 'Medium' || size === 'Large') ? '+$5.00' : '' }}
                </option>
              </select>
            </div>
            
            <div class="quantity-controls">
              <label>Qty:</label>
              <button 
                @click="decrementQuantity(pizza.id || pizza._id!)" 
                class="qty-btn"
                :disabled="quantities[pizza.id || pizza._id!] <= 1"
              >
                -
              </button>
              <span class="quantity">{{ quantities[pizza.id || pizza._id!] || 1 }}</span>
              <button @click="incrementQuantity(pizza.id || pizza._id!)" class="qty-btn">+</button>
            </div>
            
            <button @click="addPizzaToCart(pizza)" class="add-to-cart-btn">
              Add to Cart
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Cart Summary -->
    <div v-if="cartStore.itemCount > 0" class="cart-summary">
      <div class="cart-info">
        <span>{{ cartStore.itemCount }} items in cart</span>
        <span class="cart-total">${{ cartStore.totalAmount.toFixed(2) }}</span>
      </div>
      <button @click="goToCart" class="view-cart-btn">View Cart</button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { pizzaApi, type Pizza } from '../services/api'
import { cartStore } from '../stores/cart'

const router = useRouter()

// Reactive state
const pizzas = ref<Pizza[]>([])
const loading = ref(true)
const error = ref<string | null>(null)
const selectedSizes = reactive<Record<string, string>>({})
const quantities = reactive<Record<string, number>>({})

// Fetch pizzas
const fetchPizzas = async () => {
  try {
    loading.value = true
    error.value = null
    pizzas.value = await pizzaApi.getPizzas()
    
    // Initialize default sizes and quantities
    pizzas.value.forEach(pizza => {
      const id = pizza.id || pizza._id!
      selectedSizes[id] = pizza.size_options[0] // Default to first size
      quantities[id] = 1 // Default quantity
    })
  } catch (err) {
    error.value = 'Failed to load pizzas. Please try again.'
    console.error('Error fetching pizzas:', err)
  } finally {
    loading.value = false
  }
}

// Calculate price for selected size
const getPriceForSize = (pizza: Pizza, size: string) => {
  const sizeAddition = (size === 'Medium' || size === 'Large') ? 5.0 : 0.0
  return pizza.price + sizeAddition
}

// Quantity controls
const incrementQuantity = (pizzaId: string) => {
  quantities[pizzaId] = (quantities[pizzaId] || 1) + 1
}

const decrementQuantity = (pizzaId: string) => {
  if ((quantities[pizzaId] || 1) > 1) {
    quantities[pizzaId] = quantities[pizzaId] - 1
  }
}

// Add pizza to cart
const addPizzaToCart = (pizza: Pizza) => {
  const pizzaId = pizza.id || pizza._id!
  const size = selectedSizes[pizzaId]
  const quantity = quantities[pizzaId] || 1
  
  // Size price addition: Medium and Large both add $5
  const sizeAddition = (size === 'Medium' || size === 'Large') ? 5.0 : 0.0
  const unitPrice = pizza.price + sizeAddition
  
  cartStore.addToCart({
    pizza_id: pizzaId,
    pizza_name: pizza.name,
    size: size,
    quantity: quantity,
    unit_price: unitPrice,
  })
  
  // Reset quantity for this pizza
  quantities[pizzaId] = 1
  
  // Show success feedback
  alert(`Added ${quantity} ${size} ${pizza.name} to cart!`)
}

// Navigate to cart
const goToCart = () => {
  router.push('/cart')
}

// Initialize
onMounted(() => {
  fetchPizzas()
})
</script>

<style scoped>
.pizza-browse {
  max-width: 1200px;
  margin: 0 auto;
  padding: 2rem;
}

.hero-section {
  text-align: center;
  margin-bottom: 3rem;
}

.hero-section h1 {
  font-size: 3rem;
  color: #ff6b35;
  margin-bottom: 1rem;
}

.hero-section p {
  font-size: 1.2rem;
  color: #666;
}

.pricing-note {
  font-size: 1rem !important;
  color: #ff6b35 !important;
  font-weight: 600;
  background-color: #fff3e0;
  padding: 0.5rem 1rem;
  border-radius: 20px;
  display: inline-block;
  margin-top: 0.5rem;
}

.loading, .error {
  text-align: center;
  padding: 3rem;
}

.spinner {
  border: 4px solid #f3f3f3;
  border-top: 4px solid #ff6b35;
  border-radius: 50%;
  width: 50px;
  height: 50px;
  animation: spin 1s linear infinite;
  margin: 0 auto 1rem;
}

@keyframes spin {
  0% { transform: rotate(0deg); }
  100% { transform: rotate(360deg); }
}

.retry-button {
  background-color: #ff6b35;
  color: white;
  border: none;
  padding: 0.75rem 1.5rem;
  border-radius: 5px;
  cursor: pointer;
  font-size: 1rem;
  margin-top: 1rem;
}

.pizzas-grid {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(350px, 1fr));
  gap: 2rem;
  margin-bottom: 3rem;
}

.pizza-card {
  background: white;
  border-radius: 15px;
  box-shadow: 0 5px 15px rgba(0, 0, 0, 0.1);
  overflow: hidden;
  transition: transform 0.3s ease;
}

.pizza-card:hover {
  transform: translateY(-5px);
}

.pizza-image {
  height: 200px;
  overflow: hidden;
}

.pizza-image img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.pizza-info {
  padding: 1.5rem;
}

.pizza-info h3 {
  font-size: 1.5rem;
  color: #333;
  margin-bottom: 0.5rem;
}

.description {
  color: #666;
  margin-bottom: 1rem;
  line-height: 1.5;
}

.ingredients {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
  margin-bottom: 1.5rem;
}

.ingredient {
  background-color: #f0f0f0;
  padding: 0.25rem 0.75rem;
  border-radius: 15px;
  font-size: 0.875rem;
  color: #555;
}

.pizza-actions {
  border-top: 1px solid #eee;
  padding-top: 1rem;
}

.price {
  font-size: 1.5rem;
  font-weight: bold;
  color: #ff6b35;
  margin-bottom: 1rem;
}

.size-options, .quantity-controls {
  display: flex;
  align-items: center;
  gap: 0.5rem;
  margin-bottom: 1rem;
}

.size-select {
  padding: 0.5rem;
  border: 1px solid #ddd;
  border-radius: 5px;
  font-size: 1rem;
}

.qty-btn {
  background-color: #f0f0f0;
  border: 1px solid #ddd;
  border-radius: 5px;
  width: 35px;
  height: 35px;
  cursor: pointer;
  font-size: 1.2rem;
  display: flex;
  align-items: center;
  justify-content: center;
}

.qty-btn:hover:not(:disabled) {
  background-color: #e0e0e0;
}

.qty-btn:disabled {
  opacity: 0.5;
  cursor: not-allowed;
}

.quantity {
  min-width: 30px;
  text-align: center;
  font-weight: bold;
}

.add-to-cart-btn {
  background-color: #ff6b35;
  color: white;
  border: none;
  padding: 0.75rem 1.5rem;
  border-radius: 8px;
  cursor: pointer;
  font-size: 1rem;
  font-weight: bold;
  width: 100%;
  transition: background-color 0.3s ease;
}

.add-to-cart-btn:hover {
  background-color: #e55a2b;
}

.cart-summary {
  position: fixed;
  bottom: 20px;
  right: 20px;
  background: white;
  border-radius: 15px;
  box-shadow: 0 5px 25px rgba(0, 0, 0, 0.2);
  padding: 1rem 1.5rem;
  display: flex;
  align-items: center;
  gap: 1rem;
  z-index: 1000;
}

.cart-info {
  display: flex;
  flex-direction: column;
  gap: 0.25rem;
}

.cart-total {
  font-weight: bold;
  color: #ff6b35;
}

.view-cart-btn {
  background-color: #ff6b35;
  color: white;
  border: none;
  padding: 0.75rem 1.5rem;
  border-radius: 8px;
  cursor: pointer;
  font-weight: bold;
}

@media (max-width: 768px) {
  .pizzas-grid {
    grid-template-columns: 1fr;
  }
  
  .hero-section h1 {
    font-size: 2rem;
  }
  
  .cart-summary {
    position: relative;
    bottom: auto;
    right: auto;
    margin-top: 2rem;
  }
}
</style>
