# Pizza Ordering App - Implementation Plan

## 🍕 Project Overview
Transform the existing Azure Container Apps example into a simple pizza ordering application with three microservices:
- **Frontend**: Vue.js UI for browsing pizzas and placing orders
- **Backend**: FastAPI service with MongoDB for pizza data and order management
- **Processing Service**: Go service for order processing and delivery estimation

## 📋 Implementation Plan

### Phase 1: Infrastructure & Database Setup
- [ ] **1.1** Add MongoDB container to infrastructure
  - Update `containers-config.json` to include MongoDB
  - Configure persistent storage for MongoDB
  - Set up connection strings and environment variables
- [ ] **1.2** Update Bicep templates for MongoDB support
  - Add Azure Container Storage or Azure Cosmos DB MongoDB API
  - Configure networking between services
- [ ] **1.3** Update environment configuration
  - Add MongoDB connection strings
  - Configure service-to-service communication

### Phase 2: Backend Service (FastAPI + MongoDB)
- [ ] **2.1** Update Python dependencies
  - Add `motor` (async MongoDB driver)
  - Add `pydantic` for data models
  - Update `pyproject.toml`
- [ ] **2.2** Create data models
  - Pizza model (id, name, description, price, ingredients)
  - Order model (id, pizzas, total, status, estimated_delivery)
  - Cart item model
- [ ] **2.3** Implement Pizza API endpoints
  - `GET /api/pizzas` - List all available pizzas
  - `GET /api/pizzas/{id}` - Get specific pizza details
- [ ] **2.4** Implement Order API endpoints
  - `POST /api/orders` - Create new order
  - `GET /api/orders/{id}` - Get order status
- [ ] **2.5** Database initialization
  - Create sample pizzas on startup if collection is empty
  - Database connection and health checks
- [ ] **2.6** Service integration
  - Add HTTP client to communicate with processing service
  - Handle order processing requests

### Phase 3: Processing Service (Go)
- [ ] **3.1** Update Go dependencies
  - Add HTTP routing library (if needed)
  - Add JSON handling libraries
- [ ] **3.2** Create order processing models
  - Order processing request/response structures
  - Delivery estimation logic
- [ ] **3.3** Implement processing endpoints
  - `POST /api/process-order` - Process order and return estimated delivery time
  - `GET /api/health` - Health check endpoint
- [ ] **3.4** Business logic
  - Simple delivery time estimation (5-30 minutes based on order size)
  - Order status updates
  - Mock delivery tracking

### Phase 4: Frontend Service (Vue.js)
- [ ] **4.1** Update Vue.js dependencies
  - Add HTTP client (axios)
  - Add state management if needed (Pinia)
  - Add UI components library (optional)
- [ ] **4.2** Create pizza components
  - PizzaList component - Display available pizzas
  - PizzaCard component - Individual pizza display
  - PizzaDetails component - Detailed pizza view
- [ ] **4.3** Create cart functionality
  - Cart component - Display selected pizzas
  - CartItem component - Individual cart item
  - Cart state management
- [ ] **4.4** Create order flow
  - OrderSummary component - Review order before placing
  - OrderConfirmation component - Show order confirmation and estimated delivery
  - OrderStatus component - Track order progress
- [ ] **4.5** Integrate with backend APIs
  - Pizza listing and details
  - Cart management
  - Order placement and tracking
- [ ] **4.6** Update routing
  - Home page with pizza listing
  - Cart page
  - Order confirmation page
  - Order status page

### Phase 5: Integration & Testing
- [ ] **5.1** Service-to-service communication
  - Configure proper service URLs in container environment
  - Test backend to processing service communication
  - Test frontend to backend communication
- [ ] **5.2** End-to-end testing
  - Test complete order flow
  - Verify data persistence
  - Test error handling
- [ ] **5.3** Container optimization
  - Optimize Docker images
  - Configure proper health checks
  - Set appropriate resource limits

### Phase 6: Documentation & Deployment
- [ ] **6.1** Update documentation
  - Update README files for each service
  - Add API documentation
  - Update deployment instructions
- [ ] **6.2** Environment configuration
  - Create development environment config
  - Create production environment config
  - Test deployment with `azd up`
- [ ] **6.3** Final testing
  - Test in Azure Container Apps environment
  - Verify scaling and performance
  - Test service mesh communication

## 🏗️ Architecture Overview

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Frontend      │    │    Backend      │    │   Processing    │
│   (Vue.js)      │────│   (FastAPI)     │────│   Service (Go)  │
│   Port: 3000    │    │   Port: 8000    │    │   Port: 8080    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                │
                                │
                       ┌─────────────────┐
                       │    MongoDB      │
                       │   Port: 27017   │
                       └─────────────────┘
```

## 🗃️ Data Models

### Pizza
```json
{
  "id": "string",
  "name": "string",
  "description": "string",
  "price": "number",
  "ingredients": ["string"],
  "image_url": "string"
}
```

### Order
```json
{
  "id": "string",
  "pizzas": [
    {
      "pizza_id": "string",
      "quantity": "number",
      "size": "string"
    }
  ],
  "total": "number",
  "status": "string",
  "estimated_delivery": "number",
  "created_at": "datetime"
}
```

## 🚀 Sample Pizzas Data
The backend will create these sample pizzas on startup:

1. **Margherita** - Classic tomato sauce, mozzarella, fresh basil - $12.99
2. **Pepperoni** - Tomato sauce, mozzarella, pepperoni - $14.99
3. **Vegetarian** - Tomato sauce, mozzarella, bell peppers, mushrooms, olives - $15.99
4. **Hawaiian** - Tomato sauce, mozzarella, ham, pineapple - $16.99
5. **Meat Lovers** - Tomato sauce, mozzarella, pepperoni, sausage, ham - $18.99

## 📝 API Endpoints

### Backend (FastAPI)
- `GET /api/pizzas` - List all pizzas
- `GET /api/pizzas/{id}` - Get pizza details
- `POST /api/orders` - Create new order
- `GET /api/orders/{id}` - Get order status
- `GET /health` - Health check

### Processing Service (Go)
- `POST /api/process-order` - Process order and estimate delivery
- `GET /health` - Health check

## 🔧 Technology Stack
- **Frontend**: Vue.js 3, TypeScript, Vite
- **Backend**: FastAPI, Motor (MongoDB async driver), Python 3.11
- **Processing Service**: Go 1.21
- **Database**: MongoDB
- **Infrastructure**: Azure Container Apps, Bicep
- **Deployment**: Azure Developer CLI (azd)

## ✅ Progress Tracking

### Completed Tasks
- [ ] Initial project analysis
- [ ] Implementation plan created

### In Progress
- [ ] (Will be updated as work progresses)

### Next Steps
- [ ] Phase 1: Infrastructure & Database Setup

---

*Last Updated: May 26, 2025*
