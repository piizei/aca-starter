# Pizza Ordering Frontend

A modern Vue.js 3 frontend application for the Pizza Ordering App, providing an intuitive interface for browsing pizzas, managing cart, and placing orders.

## 🍕 Features

- **Pizza Catalog**: Browse available pizzas with detailed descriptions and pricing
- **Shopping Cart**: Add/remove pizzas, manage quantities and sizes
- **Order Management**: Place orders with customer information and track status
- **Responsive Design**: Mobile-friendly interface with pizza-themed styling
- **Real-time Updates**: Live cart totals and order status updates
- **TypeScript**: Type-safe development with full TypeScript support

## 🎨 User Interface

### Main Views
- **Pizza Browse** (`/`): Main pizza catalog with search and filtering
- **Cart** (`/cart`): Shopping cart management and review
- **Checkout** (`/checkout`): Order placement with customer details
- **Orders** (`/orders`): Order history and tracking
- **Order Details** (`/orders/:id`): Individual order status and details

### Key Components
- **Pizza Cards**: Interactive pizza display with add-to-cart functionality
- **Cart Store**: Persistent shopping cart with Pinia state management
- **API Service**: TypeScript-defined API integration layer
- **Loading States**: User-friendly loading indicators
- **Error Handling**: Graceful error messaging and retry mechanisms

## 🛠 Technology Stack

- **Vue.js 3**: Modern reactive frontend framework with Composition API
- **TypeScript**: Type-safe JavaScript development
- **Vite**: Fast build tool and development server
- **Vue Router**: Client-side routing for SPA navigation
- **Pinia**: State management for cart and application state
- **Axios**: HTTP client for API communication
- **CSS3**: Modern styling with CSS Grid and Flexbox

## 🚀 API Integration

### Backend Communication
The frontend communicates with the backend service via REST API:

```typescript
// API Service Configuration
const API_BASE_URL = process.env.VITE_API_BASE_URL || 'http://localhost:8000'

// Pizza Catalog
getPizzas(): Promise<Pizza[]>
getPizzaById(id: string): Promise<Pizza>

// Order Management  
createOrder(orderData: CreateOrderRequest): Promise<Order>
getOrder(id: string): Promise<Order>
updateOrderStatus(id: string, status: string): Promise<Order>
```

### Type Definitions
```typescript
interface Pizza {
  id: string
  name: string
  description: string
  price: number
  image_url: string
  ingredients: string[]
  size_options: string[]
}

interface Order {
  id: string
  customer_name: string
  customer_email: string
  customer_phone: string
  items: OrderItem[]
  total_amount: number
  status: string
  created_at: string
  estimated_delivery?: number
}
```

## 🏃‍♂️ Development Setup

### Prerequisites
- Node.js 18+ and npm
- Backend service running on port 8000

### Installation
```bash
# Install dependencies
npm install

# Start development server
npm run dev
```

The application will be available at `http://localhost:5173`

### Environment Configuration
Create a `.env.local` file:
```bash
VITE_API_BASE_URL=http://localhost:8000
```

### Build for Production
```bash
# Type-check and build
npm run build

# Preview production build
npm run preview
```

## 🐳 Docker

### Build
```bash
docker build -t pizza-frontend .
```

### Run
```bash
docker run -p 3000:8080 \
  -e VITE_API_BASE_URL=http://backend:8000 \
  pizza-frontend
```

The Dockerfile includes:
- Multi-stage build (build + nginx serving)
- Optimized production build
- Environment variable injection
- Health check endpoints

## 🧪 Testing & Development

### Component Structure
```
src/
├── components/          # Reusable UI components
├── views/              # Page-level components
│   ├── PizzaBrowseView.vue    # Main pizza catalog
│   ├── CartView.vue           # Shopping cart
│   ├── CheckoutView.vue       # Order placement
│   ├── OrdersView.vue         # Order history
│   └── OrderDetailsView.vue   # Order tracking
├── stores/             # Pinia state management
│   └── cart.ts               # Cart state and actions
├── services/           # API integration
│   └── api.ts               # Backend communication
└── router/             # Vue Router configuration
    └── index.ts             # Route definitions
```

### State Management
The cart store manages:
- Cart items and quantities
- Size selections
- Total calculations
- Persistent storage (localStorage)

```typescript
// Cart Store Usage
const cartStore = useCartStore()
cartStore.addToCart(pizza, size, quantity)
cartStore.removeFromCart(itemId)
cartStore.updateQuantity(itemId, newQuantity)
cartStore.clearCart()
```

## 🎯 User Experience Flow

1. **Browse Pizzas**: User views catalog of available pizzas
2. **Select Pizza**: User clicks on pizza to see details and add to cart
3. **Manage Cart**: User reviews selections, adjusts quantities
4. **Checkout**: User provides delivery information and places order
5. **Confirmation**: User receives order confirmation with estimated delivery
6. **Track Order**: User can check order status and delivery progress

## 🔧 Configuration

### Environment Variables
- `VITE_API_BASE_URL`: Backend API base URL
- `NODE_ENV`: Development/production environment

### Build Configuration
- Vite configuration in `vite.config.ts`
- TypeScript configuration in `tsconfig.json`
- ESLint configuration in `eslint.config.ts`

## 📱 Responsive Design

The application is fully responsive with:
- Mobile-first design approach
- Flexible grid layouts for pizza catalog
- Touch-friendly cart interactions
- Optimized forms for mobile input
- Adaptive navigation for different screen sizes

## 🔄 Integration Points

### Backend Integration
- Pizza catalog fetching from `/api/pizzas`
- Order creation via `/api/orders` 
- Order status tracking via `/api/orders/{id}`
- Real-time delivery estimates from processing service

### Error Handling
- Network error recovery
- API error message display
- Form validation feedback
- Loading state management
- Retry mechanisms for failed requests

## 📊 Performance

- Lazy loading for route-based code splitting
- Optimized bundle size with tree shaking
- Efficient state management with Pinia
- Debounced search and filtering
- Image optimization and lazy loading

## 🎨 Styling

- Custom CSS with CSS variables for theming
- Pizza-themed color palette (reds, oranges, warm tones)
- Modern card-based layout design
- Consistent spacing and typography
- Hover effects and transitions for interactivity
