# Pizza Ordering Backend Service

A FastAPI-based backend service for the Pizza Ordering App, providing REST APIs for pizza catalog management and order processing.

## 🍕 Features

- **Pizza Catalog API**: Browse available pizzas with details, pricing, and ingredients
- **Order Management**: Create, retrieve, and update pizza orders
- **MongoDB Integration**: Persistent data storage for pizzas and orders
- **Processing Service Integration**: Automatic delivery time estimation
- **Health Monitoring**: Built-in health checks for service and database connectivity
- **CORS Support**: Cross-origin requests enabled for frontend integration

## 🚀 API Endpoints

### Pizza Catalog
```
GET    /api/pizzas           - List all available pizzas
GET    /api/pizzas/{id}      - Get specific pizza details
```

### Order Management
```
POST   /api/orders           - Create a new order
GET    /api/orders/{id}      - Get order details
PUT    /api/orders/{id}/status - Update order status
```

### Health Check
```
GET    /health               - Service and database health status
```

## 📋 Data Models

### Pizza
```json
{
  "id": "string",
  "name": "string",
  "description": "string", 
  "price": "number",
  "image_url": "string",
  "ingredients": ["string"],
  "size_options": ["Small", "Medium", "Large"]
}
```

### Order
```json
{
  "id": "string",
  "customer_name": "string",
  "customer_email": "string",
  "customer_phone": "string",
  "items": [
    {
      "pizza_id": "string",
      "pizza_name": "string",
      "size": "string",
      "quantity": "number",
      "unit_price": "number",
      "total_price": "number"
    }
  ],
  "total_amount": "number",
  "status": "string",
  "created_at": "datetime",
  "estimated_delivery": "number"
}
```

## 🛠 Technology Stack

- **FastAPI**: Modern Python web framework for building APIs
- **PyMongo**: MongoDB driver for Python
- **Pydantic**: Data validation and serialization
- **Uvicorn**: ASGI server for running the application

## 🏃‍♂️ Running Locally

### Prerequisites
- Python 3.11+
- MongoDB (local or remote)

### Installation
```bash
pip install -r requirements.txt
# or using uv
uv sync
```

### Environment Variables
```bash
export MONGODB_CONNECTION_STRING="mongodb://localhost:27017"
export PROCESSING_SERVICE_URL="http://localhost:8080"
```

### Start the Service
```bash
python hello.py
# or
uvicorn hello:app --reload --host 0.0.0.0 --port 8000
```

The service will be available at `http://localhost:8000`

### API Documentation
- Swagger UI: `http://localhost:8000/docs`
- ReDoc: `http://localhost:8000/redoc`

## 🐳 Docker

### Build
```bash
docker build -t pizza-backend .
```

### Run
```bash
docker run -p 8000:8000 \
  -e MONGODB_CONNECTION_STRING="mongodb://mongodb:27017" \
  -e PROCESSING_SERVICE_URL="http://processing-service:8080" \
  pizza-backend
```

## 🧪 Testing

The backend includes sample pizza data that is automatically loaded when the database is empty:

1. **Margherita** - Classic tomato sauce, mozzarella, fresh basil ($12.99)
2. **Pepperoni** - Traditional pepperoni with mozzarella ($15.99)
3. **Hawaiian** - Ham and pineapple with mozzarella ($16.99)
4. **Quattro Stagioni** - Four seasons pizza with varied toppings ($18.99)
5. **Meat Lovers** - Multiple meats with mozzarella ($19.99)

### Test Endpoints
```bash
# Health check
curl http://localhost:8000/health

# Get pizzas
curl http://localhost:8000/api/pizzas

# Create order
curl -X POST http://localhost:8000/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "customer_name": "John Doe",
    "customer_email": "john@example.com",
    "customer_phone": "555-0123",
    "items": [
      {
        "pizza_id": "1",
        "pizza_name": "Margherita", 
        "size": "Large",
        "quantity": 2,
        "unit_price": 12.99,
        "total_price": 25.98
      }
    ]
  }'
```

## 🔧 Configuration

### MongoDB Configuration
The service connects to MongoDB using the `MONGODB_CONNECTION_STRING` environment variable. The database name is `pizza_ordering` with collections:
- `pizzas` - Pizza catalog
- `orders` - Customer orders

### Service Integration
The backend communicates with the processing service for delivery estimation using the `PROCESSING_SERVICE_URL` environment variable.

## 📊 Monitoring

The `/health` endpoint provides service status including:
- Service status
- Database connectivity
- Timestamp

Example response:
```json
{
  "status": "healthy",
  "database": "connected",
  "timestamp": "2025-05-26T12:00:00Z"
}
```
