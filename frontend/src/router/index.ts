import { createRouter, createWebHistory } from 'vue-router'
import PizzaBrowseView from '../views/PizzaBrowseView.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/',
      name: 'browse',
      component: PizzaBrowseView,
    },
    {
      path: '/cart',
      name: 'cart',
      component: () => import('../views/CartView.vue'),
    },
    {
      path: '/checkout',
      name: 'checkout',
      component: () => import('../views/CheckoutView.vue'),
    },
    {
      path: '/orders',
      name: 'orders',
      component: () => import('../views/OrdersView.vue'),
    },
    {
      path: '/order/:id',
      name: 'order-details',
      component: () => import('../views/OrderDetailsView.vue'),
    },
  ],
})

export default router
