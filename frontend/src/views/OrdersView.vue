<template>
  <div class="orders-view">
    <h1>📋 My Orders</h1>
    
    <div v-if="loading" class="loading">
      <div class="spinner"></div>
      <p>Loading your orders...</p>
    </div>
    
    <div v-else-if="error" class="error">
      <p>❌ {{ error }}</p>
      <button @click="fetchOrders" class="retry-button">Try Again</button>
    </div>
    
    <div v-else-if="orders.length === 0" class="no-orders">
      <div class="empty-icon">🍕</div>
      <h2>No orders yet</h2>
      <p>You haven't placed any orders yet. Start by ordering some delicious pizzas!</p>
      <router-link to="/" class="browse-btn">Browse Pizzas</router-link>
    </div>
    
    <div v-else class="orders-list">
      <div
        v-for="order in orders"
        :key="order.id || order._id"
        class="order-card"
        @click="viewOrderDetails(order.id || order._id!)"
      >
        <div class="order-header">
          <div class="order-id">
            <strong>Order #{{ (order.id || order._id)?.substring(0, 8) }}</strong>
          </div>
          <div class="order-status" :class="getStatusClass(order.status)">
            {{ getStatusText(order.status) }}
          </div>
        </div>
        
        <div class="order-details">
          <div class="customer-info">
            <p><strong>{{ order.customer_name }}</strong></p>
            <p>{{ order.customer_email }}</p>
            <p>{{ order.customer_phone }}</p>
          </div>
          
          <div class="order-items">
            <h4>Items:</h4>
            <ul>
              <li v-for="item in order.items" :key="`${item.pizza_id}-${item.size}`">
                {{ item.quantity }}x {{ item.pizza_name }} ({{ item.size }}) - ${{ item.total_price.toFixed(2) }}
              </li>
            </ul>
          </div>
          
          <div class="order-meta">
            <div class="order-total">
              <strong>Total: ${{ order.total_amount.toFixed(2) }}</strong>
            </div>
            <div class="order-date">
              {{ formatDate(order.created_at) }}
            </div>
            <div v-if="order.estimated_delivery" class="delivery-estimate">
              Estimated delivery: {{ order.estimated_delivery }} minutes
            </div>
          </div>
        </div>
          <div class="order-actions">
          <button @click.stop="viewOrderDetails(order.id || order._id!)" class="details-btn">
            View Details
          </button>
          <button 
            v-if="order.status === 'pending'" 
            @click.stop="cancelOrder(order.id || order._id!)"
            class="cancel-btn"
          >
            Cancel Order
          </button>
          <button 
            v-if="order.status === 'pending' || order.status === 'cancelled'" 
            @click.stop="deleteOrder(order.id || order._id!)"
            class="delete-btn"
          >
            Delete Order
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { orderApi, type Order } from '../services/api'

const router = useRouter()

// Reactive state
const orders = ref<Order[]>([])
const loading = ref(true)
const error = ref<string | null>(null)

// Fetch orders
const fetchOrders = async () => {
  try {
    loading.value = true
    error.value = null
    orders.value = await orderApi.getOrders(20) // Get last 20 orders
  } catch (err) {
    error.value = 'Failed to load orders. Please try again.'
    console.error('Error fetching orders:', err)
  } finally {
    loading.value = false
  }
}

// Helper functions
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

// Actions
const viewOrderDetails = (orderId: string) => {
  router.push(`/order/${orderId}`)
}

const cancelOrder = async (orderId: string) => {
  if (!confirm('Are you sure you want to cancel this order?')) {
    return
  }
  
  try {
    await orderApi.updateOrderStatus(orderId, 'cancelled')
    // Refresh orders list
    await fetchOrders()
    alert('Order cancelled successfully')
  } catch (err) {
    console.error('Failed to cancel order:', err)
    alert('Failed to cancel order. Please try again.')
  }
}

const deleteOrder = async (orderId: string) => {
  if (!confirm('Are you sure you want to permanently delete this order? This action cannot be undone.')) {
    return
  }
  
  try {
    await orderApi.deleteOrder(orderId)
    // Refresh orders list
    await fetchOrders()
    alert('Order deleted successfully')
  } catch (err) {
    console.error('Failed to delete order:', err)
    alert('Failed to delete order. Please try again.')
  }
}

// Initialize
onMounted(() => {
  fetchOrders()
})
</script>

<style scoped>
.orders-view {
  max-width: 1000px;
  margin: 0 auto;
  padding: 2rem;
}

.orders-view h1 {
  color: #ff6b35;
  font-size: 2.5rem;
  margin-bottom: 2rem;
  text-align: center;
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

.no-orders {
  text-align: center;
  padding: 4rem 2rem;
}

.empty-icon {
  font-size: 4rem;
  margin-bottom: 1rem;
}

.no-orders h2 {
  color: #333;
  margin-bottom: 1rem;
}

.no-orders p {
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

.orders-list {
  display: flex;
  flex-direction: column;
  gap: 1.5rem;
}

.order-card {
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 15px rgba(0, 0, 0, 0.1);
  padding: 1.5rem;
  cursor: pointer;
  transition: transform 0.3s ease, box-shadow 0.3s ease;
  border-left: 4px solid #ff6b35;
}

.order-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 5px 25px rgba(0, 0, 0, 0.15);
}

.order-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 1rem;
  padding-bottom: 1rem;
  border-bottom: 1px solid #eee;
}

.order-id {
  font-size: 1.1rem;
  color: #333;
}

.order-status {
  padding: 0.5rem 1rem;
  border-radius: 20px;
  font-weight: bold;
  font-size: 0.9rem;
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

.order-details {
  display: grid;
  grid-template-columns: 1fr 2fr 1fr;
  gap: 1.5rem;
  margin-bottom: 1rem;
}

.customer-info p {
  margin-bottom: 0.25rem;
  color: #666;
}

.order-items h4 {
  margin-bottom: 0.5rem;
  color: #333;
}

.order-items ul {
  list-style: none;
  padding: 0;
}

.order-items li {
  padding: 0.25rem 0;
  color: #666;
  font-size: 0.9rem;
}

.order-meta {
  text-align: right;
}

.order-total {
  color: #ff6b35;
  font-size: 1.2rem;
  margin-bottom: 0.5rem;
}

.order-date {
  color: #888;
  font-size: 0.9rem;
  margin-bottom: 0.25rem;
}

.delivery-estimate {
  color: #28a745;
  font-size: 0.9rem;
  font-weight: 500;
}

.order-actions {
  display: flex;
  gap: 1rem;
  border-top: 1px solid #eee;
  padding-top: 1rem;
}

.details-btn {
  background-color: #ff6b35;
  color: white;
  border: none;
  padding: 0.5rem 1rem;
  border-radius: 5px;
  cursor: pointer;
  font-weight: 500;
  transition: background-color 0.3s ease;
}

.details-btn:hover {
  background-color: #e55a2b;
}

.cancel-btn {
  background-color: #dc3545;
  color: white;
  border: none;
  padding: 0.5rem 1rem;
  border-radius: 5px;
  cursor: pointer;
  font-weight: 500;
  transition: background-color 0.3s ease;
}

.cancel-btn:hover {
  background-color: #c82333;
}

.delete-btn {
  background-color: #dc3545;
  color: white;
  border: none;
  padding: 0.5rem 1rem;
  border-radius: 5px;
  cursor: pointer;
  font-weight: 500;
  transition: background-color 0.3s ease;
  border: 2px solid #dc3545;
}

.delete-btn:hover {
  background-color: #c82333;
  border-color: #c82333;
}

@media (max-width: 768px) {
  .order-header {
    flex-direction: column;
    align-items: flex-start;
    gap: 0.5rem;
  }
  
  .order-details {
    grid-template-columns: 1fr;
    gap: 1rem;
  }
  
  .order-meta {
    text-align: left;
  }
  
  .order-actions {
    flex-direction: column;
  }
}
</style>
