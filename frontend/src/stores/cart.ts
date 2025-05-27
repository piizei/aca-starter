import { ref, computed, reactive } from 'vue'
import type { OrderItem } from '../services/api'

// Cart item with additional UI properties
export interface CartItem extends OrderItem {
  id: string // Unique cart item ID
}

// Cart store state
const cartItems = ref<CartItem[]>([])
const isCartOpen = ref(false)

// Generate unique cart item ID
const generateCartItemId = (pizzaId: string, size: string): string => {
  return `${pizzaId}-${size}-${Date.now()}`
}

// Cart store functions
export const useCartStore = () => {
  // Computed properties
  const itemCount = computed(() => {
    return cartItems.value.reduce((total, item) => total + item.quantity, 0)
  })

  const totalAmount = computed(() => {
    return cartItems.value.reduce((total, item) => total + item.total_price, 0)
  })

  const isEmpty = computed(() => cartItems.value.length === 0)

  // Actions
  const addToCart = (item: Omit<OrderItem, 'total_price'>) => {
    // Check if item with same pizza and size already exists
    const existingItemIndex = cartItems.value.findIndex(
      cartItem => cartItem.pizza_id === item.pizza_id && cartItem.size === item.size
    )

    const totalPrice = item.unit_price * item.quantity

    if (existingItemIndex !== -1) {
      // Update existing item
      const existingItem = cartItems.value[existingItemIndex]
      existingItem.quantity += item.quantity
      existingItem.total_price = existingItem.unit_price * existingItem.quantity
    } else {
      // Add new item
      const cartItem: CartItem = {
        ...item,
        id: generateCartItemId(item.pizza_id, item.size),
        total_price: totalPrice,
      }
      cartItems.value.push(cartItem)
    }
  }

  const removeFromCart = (cartItemId: string) => {
    const index = cartItems.value.findIndex(item => item.id === cartItemId)
    if (index !== -1) {
      cartItems.value.splice(index, 1)
    }
  }

  const updateQuantity = (cartItemId: string, newQuantity: number) => {
    const item = cartItems.value.find(item => item.id === cartItemId)
    if (item) {
      if (newQuantity <= 0) {
        removeFromCart(cartItemId)
      } else {
        item.quantity = newQuantity
        item.total_price = item.unit_price * newQuantity
      }
    }
  }

  const clearCart = () => {
    cartItems.value = []
  }

  const toggleCart = () => {
    isCartOpen.value = !isCartOpen.value
  }

  const openCart = () => {
    isCartOpen.value = true
  }

  const closeCart = () => {
    isCartOpen.value = false
  }

  // Get items in format ready for order creation
  const getOrderItems = (): OrderItem[] => {
    return cartItems.value.map(item => ({
      pizza_id: item.pizza_id,
      pizza_name: item.pizza_name,
      size: item.size,
      quantity: item.quantity,
      unit_price: item.unit_price,
      total_price: item.total_price,
    }))
  }

  return {
    // State
    cartItems: cartItems.value,
    isCartOpen,
    
    // Computed
    itemCount,
    totalAmount,
    isEmpty,
    
    // Actions
    addToCart,
    removeFromCart,
    updateQuantity,
    clearCart,
    toggleCart,
    openCart,
    closeCart,
    getOrderItems,
  }
}

// Export reactive store instance
export const cartStore = reactive(useCartStore())
