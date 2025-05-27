<template>
  <div class="cart-view">
    <h1>🛒 Shopping Cart</h1>
    
    <div v-if="cartStore.isEmpty" class="empty-cart">
      <div class="empty-icon">🍕</div>
      <h2>Your cart is empty</h2>
      <p>Add some delicious pizzas to get started!</p>
      <router-link to="/" class="browse-btn">Browse Pizzas</router-link>
    </div>
    
    <div v-else class="cart-content">
      <div class="cart-items">
        <div
          v-for="item in cartStore.cartItems"
          :key="item.id"
          class="cart-item"
        >
          <div class="item-details">
            <h3>{{ item.pizza_name }}</h3>
            <p class="item-size">Size: {{ item.size }}</p>
            <p class="item-price">${{ item.unit_price.toFixed(2) }} each</p>
          </div>
          
          <div class="item-controls">
            <div class="quantity-controls">
              <button 
                @click="cartStore.updateQuantity(item.id, item.quantity - 1)"
                class="qty-btn"
                :disabled="item.quantity <= 1"
              >
                -
              </button>
              <span class="quantity">{{ item.quantity }}</span>
              <button 
                @click="cartStore.updateQuantity(item.id, item.quantity + 1)"
                class="qty-btn"
              >
                +
              </button>
            </div>
            
            <div class="item-total">
              ${{ item.total_price.toFixed(2) }}
            </div>
            
            <button 
              @click="cartStore.removeFromCart(item.id)"
              class="remove-btn"
              title="Remove item"
            >
              🗑️
            </button>
          </div>
        </div>
      </div>
      
      <div class="cart-summary">
        <div class="summary-row">
          <span>Items ({{ cartStore.itemCount }}):</span>
          <span>${{ cartStore.totalAmount.toFixed(2) }}</span>
        </div>
        <div class="summary-row tax-row">
          <span>Tax (8.5%):</span>
          <span>${{ (cartStore.totalAmount * 0.085).toFixed(2) }}</span>
        </div>
        <div class="summary-row delivery-row">
          <span>Delivery:</span>
          <span>$3.99</span>
        </div>
        <div class="summary-row total-row">
          <span>Total:</span>
          <span>${{ grandTotal.toFixed(2) }}</span>
        </div>
        
        <div class="cart-actions">
          <button @click="cartStore.clearCart" class="clear-btn">
            Clear Cart
          </button>
          <button @click="proceedToCheckout" class="checkout-btn">
            Proceed to Checkout
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { cartStore } from '../stores/cart'

const router = useRouter()

// Computed properties
const grandTotal = computed(() => {
  const subtotal = cartStore.totalAmount
  const tax = subtotal * 0.085
  const delivery = 3.99
  return subtotal + tax + delivery
})

// Actions
const proceedToCheckout = () => {
  router.push('/checkout')
}
</script>

<style scoped>
.cart-view {
  max-width: 800px;
  margin: 0 auto;
  padding: 2rem;
}

.cart-view h1 {
  color: #ff6b35;
  font-size: 2.5rem;
  margin-bottom: 2rem;
  text-align: center;
}

.empty-cart {
  text-align: center;
  padding: 4rem 2rem;
}

.empty-icon {
  font-size: 4rem;
  margin-bottom: 1rem;
}

.empty-cart h2 {
  color: #333;
  margin-bottom: 1rem;
}

.empty-cart p {
  color: #666;
  margin-bottom: 2rem;
}

.browse-btn {
  background-color: #ff6b35;
  color: white;
  text-decoration: none;
  padding: 1rem 2rem;
  border-radius: 8px;
  font-weight: bold;
  display: inline-block;
  transition: background-color 0.3s ease;
}

.browse-btn:hover {
  background-color: #e55a2b;
}

.cart-content {
  display: grid;
  gap: 2rem;
}

.cart-items {
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

.cart-item {
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
  padding: 1.5rem;
  display: flex;
  justify-content: space-between;
  align-items: center;
  border-left: 4px solid #ff6b35;
}

.item-details h3 {
  color: #333;
  margin-bottom: 0.5rem;
  font-size: 1.3rem;
}

.item-size {
  color: #666;
  font-size: 0.9rem;
  margin-bottom: 0.25rem;
}

.item-price {
  color: #888;
  font-size: 0.9rem;
}

.item-controls {
  display: flex;
  align-items: center;
  gap: 1rem;
}

.quantity-controls {
  display: flex;
  align-items: center;
  gap: 0.5rem;
}

.qty-btn {
  background-color: #f0f0f0;
  border: 1px solid #ddd;
  border-radius: 50%;
  width: 35px;
  height: 35px;
  cursor: pointer;
  font-size: 1.2rem;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: background-color 0.3s ease;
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
  font-size: 1.1rem;
}

.item-total {
  font-weight: bold;
  color: #ff6b35;
  font-size: 1.2rem;
  min-width: 80px;
  text-align: right;
}

.remove-btn {
  background: none;
  border: none;
  font-size: 1.2rem;
  cursor: pointer;
  padding: 0.5rem;
  border-radius: 50%;
  transition: background-color 0.3s ease;
}

.remove-btn:hover {
  background-color: rgba(255, 0, 0, 0.1);
}

.cart-summary {
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 15px rgba(0, 0, 0, 0.1);
  padding: 2rem;
  border-top: 4px solid #ff6b35;
}

.summary-row {
  display: flex;
  justify-content: space-between;
  margin-bottom: 1rem;
  font-size: 1.1rem;
}

.tax-row, .delivery-row {
  color: #666;
  font-size: 1rem;
}

.total-row {
  border-top: 2px solid #eee;
  padding-top: 1rem;
  font-weight: bold;
  font-size: 1.3rem;
  color: #ff6b35;
}

.cart-actions {
  display: flex;
  gap: 1rem;
  margin-top: 2rem;
}

.clear-btn {
  background-color: #6c757d;
  color: white;
  border: none;
  padding: 1rem 1.5rem;
  border-radius: 8px;
  cursor: pointer;
  font-weight: bold;
  flex: 1;
  transition: background-color 0.3s ease;
}

.clear-btn:hover {
  background-color: #5a6268;
}

.checkout-btn {
  background-color: #ff6b35;
  color: white;
  border: none;
  padding: 1rem 1.5rem;
  border-radius: 8px;
  cursor: pointer;
  font-weight: bold;
  flex: 2;
  font-size: 1.1rem;
  transition: background-color 0.3s ease;
}

.checkout-btn:hover {
  background-color: #e55a2b;
}

@media (max-width: 768px) {
  .cart-item {
    flex-direction: column;
    align-items: flex-start;
    gap: 1rem;
  }
  
  .item-controls {
    width: 100%;
    justify-content: space-between;
  }
  
  .cart-actions {
    flex-direction: column;
  }
}
</style>
