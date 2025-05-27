import axios from 'axios'
import type { AxiosError, AxiosResponse, InternalAxiosRequestConfig } from 'axios'

// Get backend URL from environment variable or use default
const BACKEND_URL = '/'

const api = axios.create({
  baseURL: BACKEND_URL,
  timeout: 10000,
  headers: {
    'Content-Type': 'application/json',
  },
})

// Request interceptor
api.interceptors.request.use(
  (config: InternalAxiosRequestConfig) => {
    console.log(`API Request: ${config.method?.toUpperCase()} ${config.url}`)
    return config
  },
  (error: AxiosError) => {
    return Promise.reject(error)
  }
)

// Response interceptor
api.interceptors.response.use(
  (response: AxiosResponse) => {
    console.log(`API Response: ${response.status} ${response.config.url}`)
    return response
  },
  (error: AxiosError) => {
    console.error('API Error:', error.response?.data || error.message)
    return Promise.reject(error)
  }
)

// Types
export interface Pizza {
  id?: string
  _id?: string
  name: string
  description: string
  price: number
  image_url: string
  ingredients: string[]
  size_options: string[]
}

export interface OrderItem {
  pizza_id: string
  pizza_name: string
  size: string
  quantity: number
  unit_price: number
  total_price: number
}

export interface Order {
  id?: string
  _id?: string
  customer_name: string
  customer_email: string
  customer_phone: string
  items: OrderItem[]
  total_amount: number
  status: string
  created_at: string
  estimated_delivery?: number
}

export interface CreateOrderRequest {
  customer_name: string
  customer_email: string
  customer_phone: string
  items: OrderItem[]
}

// API functions
export const pizzaApi = {
  // Get all pizzas
  async getPizzas(): Promise<Pizza[]> {
    const response = await api.get('/api/pizzas')
    return response.data
  },

  // Get single pizza
  async getPizza(id: string): Promise<Pizza> {
    const response = await api.get(`/api/pizzas/${id}`)
    return response.data
  },
}

export const orderApi = {
  // Create order
  async createOrder(orderData: CreateOrderRequest): Promise<{ order_id: string; message: string; total_amount: number }> {
    const response = await api.post('/api/orders', orderData)
    return response.data
  },

  // Get order details
  async getOrder(orderId: string): Promise<Order> {
    const response = await api.get(`/api/orders/${orderId}`)
    return response.data
  },

  // Get recent orders
  async getOrders(limit: number = 10): Promise<Order[]> {
    const response = await api.get(`/api/orders?limit=${limit}`)
    return response.data
  },

  // Delete order
  async deleteOrder(orderId: string): Promise<{ message: string }> {
    const response = await api.delete(`/api/orders/${orderId}`)
    return response.data
  },

  // Update order status
  async updateOrderStatus(orderId: string, status: string): Promise<{ message: string }> {
    const response = await api.put(`/api/orders/${orderId}/status`, { status })
    return response.data
  },
}

export const healthApi = {
  // Health check
  async checkHealth(): Promise<{ status: string; database: string }> {
    const response = await api.get('/health')
    return response.data
  },
}

export default api
