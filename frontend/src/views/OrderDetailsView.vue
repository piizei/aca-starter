<template>
  <div class="order-details-view">
    <div v-if="loading" class="loading">
      <div class="spinner"></div>
      <p>Loading order details...</p>
    </div>
    
    <div v-else-if="error" class="error">
      <p>❌ {{ error }}</p>
      <button @click="fetchOrderDetails" class="retry-button">Try Again</button>
      <router-link to="/orders" class="back-link">← Back to Orders</router-link>
    </div>
    
    <div v-else-if="order" class="order-content">
      <div class="order-header">
        <div class="header-left">
          <h1>Order #{{ orderId.substring(0, 8) }}</h1>
          <div class="order-status" :class="getStatusClass(order.status)">
            {{ getStatusText(order.status) }}
          </div>
        </div>
        <div class="header-right">
          <router-link to="/orders" class="back-link">← Back to Orders</router-link>
        </div>
      </div>
      
      <div class="order-grid">
        <!-- Customer Information -->
        <div class="info-card">
          <h2>👤 Customer Information</h2>
          <div class="info-content">
            <p><strong>Name:</strong> {{ order.customer_name }}</p>
            <p><strong>Email:</strong> {{ order.customer_email }}</p>
            <p><strong>Phone:</strong> {{ order.customer_phone }}</p>
          </div>
        </div>
        
        <!-- Order Information -->
        <div class="info-card">
          <h2>📋 Order Information</h2>
          <div class="info-content">
            <p><strong>Order Date:</strong> {{ formatDate(order.created_at) }}</p>
            <p><strong>Status:</strong> {{ getStatusText(order.status) }}</p>
            <p v-if="order.estimated_delivery">
              <strong>Estimated Delivery:</strong> {{ order.estimated_delivery }} minutes
            </p>
            <p><strong>Total Amount:</strong> ${{ order.total_amount.toFixed(2) }}</p>
          </div>
        </div>
        
        <!-- Order Items -->
        <div class="items-card">
          <h2>🍕 Order Items</h2>
          <div class="items-list">
            <div 
              v-for="item in order.items" 
              :key="`${item.pizza_id}-${item.size}`"
              class="order-item"
            >
              <div class="item-info">
                <h3>{{ item.pizza_name }}</h3>
                <p class="item-details">Size: {{ item.size }} | Quantity: {{ item.quantity }}</p>
                <p class="item-price">Unit Price: ${{ item.unit_price.toFixed(2) }}</p>
              </div>
              <div class="item-total">
                ${{ item.total_price.toFixed(2) }}
              </div>
            </div>
          </div>
          
          <div class="order-totals">
            <div class="total-line">
              <span>Subtotal:</span>
              <span>${{ order.total_amount.toFixed(2) }}</span>
            </div>
            <div class="total-line">
              <span>Tax (8.5%):</span>
              <span>${{ (order.total_amount * 0.085).toFixed(2) }}</span>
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
        
        <!-- Order Timeline -->
        <div class="timeline-card">
          <h2>📈 Order Progress</h2>
          <div class="timeline">
            <div class="timeline-item" :class="{ active: isStatusReached('pending') }">
              <div class="timeline-icon">⏳</div>
              <div class="timeline-content">
                <h4>Order Placed</h4>
                <p>Your order has been received</p>
              </div>
            </div>
            <div class="timeline-item" :class="{ active: isStatusReached('preparing') }">
              <div class="timeline-icon">👨‍🍳</div>
              <div class="timeline-content">
                <h4>Preparing</h4>
                <p>Chef is preparing your pizzas</p>
              </div>
            </div>
            <div class="timeline-item" :class="{ active: isStatusReached('baking') }">
              <div class="timeline-icon">🔥</div>
              <div class="timeline-content">
                <h4>Baking</h4>
                <p>Your pizzas are in the oven</p>
              </div>
            </div>
            <div class="timeline-item" :class="{ active: isStatusReached('ready') }">
              <div class="timeline-icon">✅</div>
              <div class="timeline-content">
                <h4>Ready for Delivery</h4>
                <p>Your order is ready to go</p>
              </div>
            </div>
            <div class="timeline-item" :class="{ active: isStatusReached('delivered') }">
              <div class="timeline-icon">🚚</div>
              <div class="timeline-content">
                <h4>Delivered</h4>
                <p>Enjoy your delicious pizzas!</p>
              </div>
            </div>
          </div>
        </div>
      </div>
      
      <!-- Order Actions -->
      <div class="order-actions">
        <button 
          v-if="order.status === 'pending'" 
          @click="cancelOrder"
          class="cancel-btn"
        >
          Cancel Order
        </button>
        <button @click="orderAgain" class="reorder-btn">
          Order Again
        </button>
        <button @click="refreshOrder" class="refresh-btn">
          Refresh Status
        </button>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { orderApi, type Order } from '../services/api'
import { cartStore } from '../stores/cart'

const router = useRouter()
const route = useRoute()

// Get order ID from route params
const orderId = route.params.id as string

// Reactive state
const order = ref<Order | null>(null)
const loading = ref(true)
const error = ref<string | null>(null)

// Computed properties
const grandTotal = computed(() => {
  if (!order.value) return 0
  const subtotal = order.value.total_amount
  const tax = subtotal * 0.085
  const delivery = 3.99
  return subtotal + tax + delivery
})

// Status helpers
const statusOrder = ['pending', 'preparing', 'baking', 'ready', 'delivered']

const isStatusReached = (status: string) => {
  if (!order.value) return false
  const currentIndex = statusOrder.indexOf(order.value.status.toLowerCase())
  const checkIndex = statusOrder.indexOf(status.toLowerCase())
  return currentIndex >= checkIndex
}

const getStatusClass = (status: string) => {
  switch (status.toLowerCase()) {
    case 'pending':
      return 'status-pending'
    case 'preparing':
      return 'status-preparing'
    case 'baking':
      return 'status-baking'
    case 'ready':
      return 'status-ready'
    case 'delivered':
      return 'status-delivered'
    case 'cancelled':
      return 'status-cancelled'
    default:
      return 'status-unknown'
  }
}

const getStatusText = (status: string) => {
  switch (status.toLowerCase()) {
    case 'pending':
      return '⏳ Pending'
    case 'preparing':
      return '👨‍🍳 Preparing'
    case 'baking':
      return '🔥 Baking'
    case 'ready':
      return '✅ Ready'
    case 'delivered':
      return '🚚 Delivered'
    case 'cancelled':
      return '❌ Cancelled'
    default:
      return '❓ Unknown'
  }
}

const formatDate = (dateString: string) => {
  const date = new Date(dateString)
  return date.toLocaleDateString() + ' ' + date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
}

// API calls
const fetchOrderDetails = async () => {
  try {
    loading.value = true
    error.value = null
    order.value = await orderApi.getOrder(orderId)
  } catch (err) {
    error.value = 'Failed to load order details. Please try again.'
    console.error('Error fetching order details:', err)
  } finally {
    loading.value = false
  }
}

// Actions
const cancelOrder = async () => {
  if (!confirm('Are you sure you want to cancel this order?')) {
    return
  }
  
  try {
    await orderApi.updateOrderStatus(orderId, 'cancelled')
    await fetchOrderDetails() // Refresh order details
    alert('Order cancelled successfully')
  } catch (err) {
    console.error('Failed to cancel order:', err)
    alert('Failed to cancel order. Please try again.')
  }
}

const orderAgain = () => {
  if (!order.value) return
  
  // Add all items from this order back to cart
  order.value.items.forEach(item => {
    cartStore.addToCart({
      pizza_id: item.pizza_id,
      pizza_name: item.pizza_name,
      size: item.size,
      quantity: item.quantity,
      unit_price: item.unit_price,
    })
  })
  
  alert(`Added ${order.value.items.length} items to cart!`)
  router.push('/cart')
}

const refreshOrder = () => {
  fetchOrderDetails()
}

// Initialize
onMounted(() => {
  fetchOrderDetails()
})
</script>

<style scoped>
.order-details-view {
  max-width: 1200px;
  margin: 0 auto;
  padding: 2rem;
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
  margin: 0 1rem;
}

.back-link {
  color: #666;
  text-decoration: none;
  font-weight: 500;
  padding: 0.5rem 1rem;
  border-radius: 5px;
  transition: background-color 0.3s ease;
}

.back-link:hover {
  background-color: #f0f0f0;
}

.order-header {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  margin-bottom: 2rem;
  padding-bottom: 1rem;
  border-bottom: 2px solid #eee;
}

.header-left h1 {
  color: #ff6b35;
  font-size: 2.5rem;
  margin-bottom: 0.5rem;
}

.order-status {
  padding: 0.5rem 1rem;
  border-radius: 20px;
  font-weight: bold;
  font-size: 1rem;
  display: inline-block;
}

.status-pending {
  background-color: #fff3cd;
  color: #856404;
}

.status-preparing {
  background-color: #d1ecf1;
  color: #0c5460;
}

.status-baking {
  background-color: #f8d7da;
  color: #721c24;
}

.status-ready {
  background-color: #d4edda;
  color: #155724;
}

.status-delivered {
  background-color: #d1f2eb;
  color: #00695c;
}

.status-cancelled {
  background-color: #f5c6cb;
  color: #721c24;
}

.order-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 2rem;
  margin-bottom: 2rem;
}

.info-card, .items-card, .timeline-card {
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 15px rgba(0, 0, 0, 0.1);
  padding: 1.5rem;
}

.items-card, .timeline-card {
  grid-column: 1 / -1;
}

.info-card h2, .items-card h2, .timeline-card h2 {
  color: #333;
  margin-bottom: 1rem;
  padding-bottom: 0.5rem;
  border-bottom: 2px solid #ff6b35;
}

.info-content p {
  margin-bottom: 0.75rem;
  line-height: 1.5;
}

.items-list {
  margin-bottom: 1.5rem;
}

.order-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 1rem 0;
  border-bottom: 1px solid #eee;
}

.order-item:last-child {
  border-bottom: none;
}

.item-info h3 {
  color: #333;
  margin-bottom: 0.5rem;
}

.item-details {
  color: #666;
  font-size: 0.9rem;
  margin-bottom: 0.25rem;
}

.item-price {
  color: #888;
  font-size: 0.9rem;
}

.item-total {
  font-weight: bold;
  color: #ff6b35;
  font-size: 1.2rem;
}

.order-totals {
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

.timeline {
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

.timeline-item {
  display: flex;
  align-items: center;
  gap: 1rem;
  opacity: 0.5;
  transition: opacity 0.3s ease;
}

.timeline-item.active {
  opacity: 1;
}

.timeline-icon {
  width: 40px;
  height: 40px;
  border-radius: 50%;
  background-color: #f0f0f0;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 1.2rem;
  border: 2px solid #ddd;
}

.timeline-item.active .timeline-icon {
  background-color: #ff6b35;
  border-color: #ff6b35;
  color: white;
}

.timeline-content h4 {
  margin-bottom: 0.25rem;
  color: #333;
}

.timeline-content p {
  color: #666;
  font-size: 0.9rem;
}

.order-actions {
  display: flex;
  gap: 1rem;
  justify-content: center;
  flex-wrap: wrap;
}

.cancel-btn, .reorder-btn, .refresh-btn {
  padding: 1rem 1.5rem;
  border: none;
  border-radius: 8px;
  cursor: pointer;
  font-weight: bold;
  transition: background-color 0.3s ease;
}

.cancel-btn {
  background-color: #dc3545;
  color: white;
}

.cancel-btn:hover {
  background-color: #c82333;
}

.reorder-btn {
  background-color: #ff6b35;
  color: white;
}

.reorder-btn:hover {
  background-color: #e55a2b;
}

.refresh-btn {
  background-color: #28a745;
  color: white;
}

.refresh-btn:hover {
  background-color: #218838;
}

@media (max-width: 768px) {
  .order-header {
    flex-direction: column;
    gap: 1rem;
  }
  
  .order-grid {
    grid-template-columns: 1fr;
  }
  
  .order-item {
    flex-direction: column;
    align-items: flex-start;
    gap: 0.5rem;
  }
  
  .item-total {
    align-self: flex-end;
  }
  
  .order-actions {
    flex-direction: column;
  }
}
</style>
