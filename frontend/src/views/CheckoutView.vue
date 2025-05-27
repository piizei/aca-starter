<template>
  <div class="checkout-view">
    <h1>🍕 Checkout</h1>
    
    <div v-if="cartStore.isEmpty" class="empty-checkout">
      <p>Your cart is empty. Please add some pizzas first!</p>
      <router-link to="/" class="browse-btn">Browse Pizzas</router-link>
    </div>
    
    <div v-else class="checkout-content">
      <div class="checkout-sections">
        <!-- Order Summary -->
        <div class="order-summary">
          <h2>Order Summary</h2>
          <div class="summary-items">
            <div 
              v-for="item in cartStore.cartItems" 
              :key="item.id"
              class="summary-item"
            >
              <span class="item-name">{{ item.pizza_name }} ({{ item.size }})</span>
              <span class="item-qty">x{{ item.quantity }}</span>
              <span class="item-price">${{ item.total_price.toFixed(2) }}</span>
            </div>
          </div>
          
          <div class="summary-totals">
            <div class="total-line">
              <span>Subtotal:</span>
              <span>${{ cartStore.totalAmount.toFixed(2) }}</span>
            </div>
            <div class="total-line">
              <span>Tax (8.5%):</span>
              <span>${{ (cartStore.totalAmount * 0.085).toFixed(2) }}</span>
            </div>
            <div class="total-line">
              <span>Delivery:</span>
              <span>$3.99</span>
            </div>
            <div class="total-line grand-total">
              <span>Total:</span>
              <span>${{ grandTotal.toFixed(2) }}</span>
            </div>
          </div>
        </div>
        
        <!-- Customer Information -->
        <div class="customer-info">
          <h2>Customer Information</h2>
          <form @submit.prevent="placeOrder" class="checkout-form">
            <div class="form-group">
              <label for="name">Full Name *</label>
              <input
                id="name"
                v-model="customerForm.name"
                type="text"
                required
                class="form-input"
                placeholder="Enter your full name"
              />
            </div>
            
            <div class="form-group">
              <label for="email">Email Address *</label>
              <input
                id="email"
                v-model="customerForm.email"
                type="email"
                required
                class="form-input"
                placeholder="Enter your email"
              />
            </div>
            
            <div class="form-group">
              <label for="phone">Phone Number *</label>
              <input
                id="phone"
                v-model="customerForm.phone"
                type="tel"
                required
                class="form-input"
                placeholder="Enter your phone number"
              />
            </div>
            
            <div class="form-group">
              <label for="address">Delivery Address *</label>
              <textarea
                id="address"
                v-model="customerForm.address"
                required
                class="form-input"
                rows="3"
                placeholder="Enter your delivery address"
              ></textarea>
            </div>
            
            <div class="form-actions">
              <button type="button" @click="goBackToCart" class="back-btn">
                ← Back to Cart
              </button>
              <button 
                type="submit" 
                class="place-order-btn"
                :disabled="isPlacingOrder"
              >
                <span v-if="isPlacingOrder">Placing Order...</span>
                <span v-else>Place Order (${{ grandTotal.toFixed(2) }})</span>
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>
    
    <!-- Success Modal -->
    <div v-if="showSuccessModal" class="modal-overlay" @click="closeSuccessModal">
      <div class="success-modal" @click.stop>
        <div class="success-icon">✅</div>
        <h2>Order Placed Successfully!</h2>
        <p>Your order #{{ orderResult?.order_id }} has been placed.</p>
        <p v-if="estimatedDelivery">
          Estimated delivery: <strong>{{ estimatedDelivery }} minutes</strong>
        </p>
        <div class="modal-actions">
          <button @click="viewOrderDetails" class="view-order-btn">
            View Order Details
          </button>
          <button @click="orderMore" class="order-more-btn">
            Order More Pizzas
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, reactive } from 'vue'
import { useRouter } from 'vue-router'
import { cartStore } from '../stores/cart'
import { orderApi } from '../services/api'

const router = useRouter()

// Reactive state
const isPlacingOrder = ref(false)
const showSuccessModal = ref(false)
const orderResult = ref<{ order_id: string; message: string; total_amount: number } | null>(null)
const estimatedDelivery = ref<number | null>(null)

const customerForm = reactive({
  name: '',
  email: '',
  phone: '',
  address: ''
})

// Computed properties
const grandTotal = computed(() => {
  const subtotal = cartStore.totalAmount
  const tax = subtotal * 0.085
  const delivery = 3.99
  return subtotal + tax + delivery
})

// Actions
const goBackToCart = () => {
  router.push('/cart')
}

const placeOrder = async () => {
  if (cartStore.isEmpty) {
    alert('Your cart is empty!')
    return
  }
  
  try {
    isPlacingOrder.value = true
    
    const orderRequest = {
      customer_name: customerForm.name,
      customer_email: customerForm.email,
      customer_phone: customerForm.phone,
      items: cartStore.getOrderItems()
    }
    
    const result = await orderApi.createOrder(orderRequest)
    orderResult.value = result
    
    // Try to get the estimated delivery time from the order
    try {
      const orderDetails = await orderApi.getOrder(result.order_id)
      estimatedDelivery.value = orderDetails.estimated_delivery || null
    } catch (err) {
      console.warn('Could not fetch order details for delivery estimation:', err)
    }
    
    // Clear cart and show success
    cartStore.clearCart()
    showSuccessModal.value = true
    
  } catch (error) {
    console.error('Failed to place order:', error)
    alert('Failed to place order. Please try again.')
  } finally {
    isPlacingOrder.value = false
  }
}

const closeSuccessModal = () => {
  showSuccessModal.value = false
}

const viewOrderDetails = () => {
  if (orderResult.value) {
    router.push(`/order/${orderResult.value.order_id}`)
  }
}

const orderMore = () => {
  showSuccessModal.value = false
  router.push('/')
}
</script>

<style scoped>
.checkout-view {
  max-width: 1000px;
  margin: 0 auto;
  padding: 2rem;
}

.checkout-view h1 {
  color: #ff6b35;
  font-size: 2.5rem;
  margin-bottom: 2rem;
  text-align: center;
}

.empty-checkout {
  text-align: center;
  padding: 4rem 2rem;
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

.checkout-sections {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 3rem;
}

.order-summary, .customer-info {
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 15px rgba(0, 0, 0, 0.1);
  padding: 2rem;
}

.order-summary h2, .customer-info h2 {
  color: #333;
  margin-bottom: 1.5rem;
  padding-bottom: 0.5rem;
  border-bottom: 2px solid #ff6b35;
}

.summary-items {
  margin-bottom: 1.5rem;
}

.summary-item {
  display: grid;
  grid-template-columns: 1fr auto auto;
  gap: 1rem;
  padding: 0.75rem 0;
  border-bottom: 1px solid #eee;
}

.item-name {
  font-weight: 500;
}

.item-qty {
  color: #666;
}

.item-price {
  font-weight: bold;
  color: #ff6b35;
}

.summary-totals {
  border-top: 2px solid #eee;
  padding-top: 1rem;
}

.total-line {
  display: flex;
  justify-content: space-between;
  margin-bottom: 0.5rem;
}

.grand-total {
  font-weight: bold;
  font-size: 1.2rem;
  color: #ff6b35;
  border-top: 1px solid #ddd;
  padding-top: 0.5rem;
  margin-top: 0.5rem;
}

.checkout-form {
  display: flex;
  flex-direction: column;
  gap: 1.5rem;
}

.form-group {
  display: flex;
  flex-direction: column;
}

.form-group label {
  font-weight: 600;
  margin-bottom: 0.5rem;
  color: #333;
}

.form-input {
  padding: 1rem;
  border: 2px solid #ddd;
  border-radius: 8px;
  font-size: 1rem;
  transition: border-color 0.3s ease;
}

.form-input:focus {
  outline: none;
  border-color: #ff6b35;
}

.form-actions {
  display: flex;
  gap: 1rem;
  margin-top: 1rem;
}

.back-btn {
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

.back-btn:hover {
  background-color: #5a6268;
}

.place-order-btn {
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

.place-order-btn:hover:not(:disabled) {
  background-color: #e55a2b;
}

.place-order-btn:disabled {
  opacity: 0.7;
  cursor: not-allowed;
}

.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background-color: rgba(0, 0, 0, 0.5);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1000;
}

.success-modal {
  background: white;
  border-radius: 15px;
  padding: 3rem;
  max-width: 500px;
  width: 90%;
  text-align: center;
  box-shadow: 0 10px 30px rgba(0, 0, 0, 0.3);
}

.success-icon {
  font-size: 4rem;
  margin-bottom: 1rem;
}

.success-modal h2 {
  color: #ff6b35;
  margin-bottom: 1rem;
}

.success-modal p {
  color: #666;
  margin-bottom: 1rem;
  line-height: 1.5;
}

.modal-actions {
  display: flex;
  gap: 1rem;
  margin-top: 2rem;
}

.view-order-btn, .order-more-btn {
  flex: 1;
  padding: 1rem;
  border: none;
  border-radius: 8px;
  cursor: pointer;
  font-weight: bold;
  transition: background-color 0.3s ease;
}

.view-order-btn {
  background-color: #ff6b35;
  color: white;
}

.view-order-btn:hover {
  background-color: #e55a2b;
}

.order-more-btn {
  background-color: #f8f9fa;
  color: #333;
  border: 2px solid #ddd;
}

.order-more-btn:hover {
  background-color: #e9ecef;
}

@media (max-width: 768px) {
  .checkout-sections {
    grid-template-columns: 1fr;
    gap: 2rem;
  }
  
  .form-actions {
    flex-direction: column;
  }
  
  .modal-actions {
    flex-direction: column;
  }
}
</style>
