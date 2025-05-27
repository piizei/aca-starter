# Pizza Order Processing Service

A Go-based microservice that handles pizza order processing and delivery time estimation for the Pizza Ordering App.

## 🚀 Features

- **Order Processing**: Process pizza orders with delivery time estimation
- **Delivery Estimation**: Calculate realistic delivery times based on multiple factors
- **Health Monitoring**: Built-in health checks for service availability
- **JSON API**: RESTful endpoints with JSON request/response format

## 📋 API Endpoints

### Order Processing
```
POST   /api/process-order      - Process order and return delivery estimate
POST   /api/estimate-delivery  - Standalone delivery time estimation
```

### Health Check
```
GET    /health                 - Service health status
```

## 🧮 Delivery Estimation Algorithm

The service calculates delivery time based on multiple factors:

1. **Base Preparation Time**: 15 minutes baseline
2. **Item Preparation**: 3 minutes per pizza
3. **Kitchen Load Factor**: 0-10 minutes (randomized)
4. **Delivery Time**: 10-20 minutes (randomized)

**Total Range**: Typically 15-45 minutes depending on order complexity

## 📊 Request/Response Examples

### Process Order
```bash
curl -X POST http://localhost:8080/api/process-order \
  -H "Content-Type: application/json" \
  -d '{
    "order_id": "order_123",
    "items_count": 3
  }'
```

**Response:**
```json
{
  "order_id": "order_123",
  "estimated_delivery_minutes": 32,
  "processing_status": "processed",
  "message": "Order order_123 processed successfully. Estimated delivery in 32 minutes.",
  "timestamp": "2025-05-26T12:00:00Z"
}
```

### Estimate Delivery
```bash
curl -X POST http://localhost:8080/api/estimate-delivery \
  -H "Content-Type: application/json" \
  -d '{
    "pizza_count": 2,
    "location": "downtown"
  }'
```

**Response:**
```json
{
  "estimated_minutes": 28,
  "factors": [
    "Base preparation: 15 minutes",
    "Items preparation: 6 minutes (2 items)",
    "Kitchen load: 5 minutes",
    "Delivery time: 12 minutes"
  ],
  "timestamp": "2025-05-26T12:00:00Z"
}
```

### Health Check
```bash
curl http://localhost:8080/health
```

**Response:**
```json
{
  "status": "healthy",
  "service": "Pizza Order Processing Service",
  "timestamp": "2025-05-26T12:00:00Z"
}
```

## 🛠 Technology Stack

- **Go 1.21**: Modern, fast, and efficient backend language
- **Standard Library**: HTTP server and JSON handling
- **Docker**: Containerized deployment
- **JSON API**: RESTful service design

## 🏃‍♂️ Running Locally

### Prerequisites
- Go 1.21 or later

### Installation
```bash
# Clone and navigate to directory
cd processing-service

# Install dependencies (if any)
go mod tidy
```

### Start the Service
```bash
go run main.go
```

The service will be available at `http://localhost:8080`

### Environment Variables
```bash
export PORT=8080                    # Service port (default: 8080)
export BACKEND_URL=http://backend:8000          # Backend service URL (optional)
export FRONTEND_URL=http://frontend:8080        # Frontend service URL (optional)
```

## 🐳 Docker

### Build
```bash
docker build -t pizza-processing .
```

### Run
```bash
docker run -p 8080:8080 pizza-processing
```

### Multi-stage Build
The Dockerfile uses a multi-stage build for optimal image size:
- Build stage: Compiles Go binary
- Runtime stage: Minimal container with just the binary

## 🧪 Testing

### Manual Testing
```bash
# Health check
curl http://localhost:8080/health

# Test delivery estimation
curl -X POST http://localhost:8080/api/estimate-delivery \
  -H "Content-Type: application/json" \
  -d '{"pizza_count": 1}'

# Test order processing
curl -X POST http://localhost:8080/api/process-order \
  -H "Content-Type: application/json" \
  -d '{"order_id": "test_123", "items_count": 2}'
```

### Expected Behavior
- Health endpoint always returns 200 OK
- Delivery estimation returns time between 15-45 minutes
- Order processing includes breakdown of time factors
- All responses include timestamps
- Invalid requests return 400 Bad Request with error messages

## 🔧 Configuration

### Service Configuration
The service uses minimal configuration:
- **Port**: Configurable via `PORT` environment variable (default: 8080)
- **CORS**: Enabled for all origins (development setup)
- **Logging**: Request logging to stdout

### Integration
This service is designed to be called by the backend service during order processing. It can also be used standalone for delivery time estimates.

## 📊 Monitoring

The service provides:
- Health check endpoint for container orchestration
- Request logging for debugging
- Error handling with appropriate HTTP status codes
- JSON error responses for client integration

## 🔄 Service Integration

The processing service integrates with the backend service:
1. Backend receives order from frontend
2. Backend calls processing service for delivery estimation
3. Processing service calculates and returns delivery time
4. Backend includes delivery time in order response
5. Frontend displays estimated delivery to customer
docker run -p 3000:3000 -e PORT=3000 processing-service
```

## Example Responses

### GET /
```json
{
  "service": "processing-service",
  "version": "1.0.0",
  "endpoints": ["/hello", "/health"],
  "timestamp": "2025-05-23T10:30:00Z"
}
```

### GET /hello
```json
{
  "message": "Hello from Processing Service!",
  "service": "processing-service",
  "timestamp": "2025-05-23T10:30:00Z"
}
```

### GET /health
```json
{
  "status": "healthy",
  "service": "processing-service",
  "timestamp": "2025-05-23T10:30:00Z"
}
```

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `PORT` | `8080` | Port number for the HTTP server |

## Docker Image Details

- Multi-stage build for optimized image size
- Uses Alpine Linux for minimal footprint
- Runs as non-root user for security
- Includes health check endpoint
- Exposes port 8080
