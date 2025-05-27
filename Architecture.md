# Pizza Ordering App 🍕

A modern microservices-based pizza ordering application built with Azure Container Apps, featuring a Vue.js frontend, FastAPI backend, Go processing service, and MongoDB database.

## 🏗️ Architecture

This application demonstrates a complete microservices architecture with:

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Frontend      │    │    Backend      │    │   Processing    │
│   (Vue.js)      │────│   (FastAPI)     │────│   Service (Go)  │
│   Port: 8080    │    │   Port: 8000    │    │   Port: 8080    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                │
                                │
                       ┌─────────────────┐
                       │    MongoDB      │
                       │   Port: 27017   │
                       └─────────────────┘
```

## 🚀 Features

### Customer Experience
- **Pizza Catalog**: Browse 5 different pizza varieties with detailed descriptions
- **Shopping Cart**: Add pizzas with size/quantity selection, persistent cart state
- **Order Placement**: Complete checkout with customer information
- **Order Tracking**: Real-time order status and delivery estimation
- **Responsive Design**: Mobile-friendly interface with pizza-themed styling

### Technical Features
- **Microservices Architecture**: Loosely coupled services with clear boundaries
- **Service Mesh Communication**: Dynamic service discovery via environment variables
- **Real-time Processing**: Delivery time estimation with multiple factors
- **Data Persistence**: MongoDB for pizza catalog and order history
- **Health Monitoring**: Built-in health checks for all services
- **Container Orchestration**: Azure Container Apps with auto-scaling
- **Infrastructure as Code**: Bicep templates for reproducible deployments

## 🛠️ Technology Stack

| Component | Technology | Purpose |
|-----------|------------|---------|
| **Frontend** | Vue.js 3, TypeScript, Vite | User interface and cart management |
| **Backend** | FastAPI, Python 3.11, PyMongo | REST API and business logic |
| **Processing Service** | Go 1.21 | Order processing and delivery estimation |
| **Database** | MongoDB | Data persistence for pizzas and orders |
| **Infrastructure** | Azure Container Apps, Bicep | Cloud hosting and orchestration |
| **Deployment** | Azure Developer CLI (azd) | Automated deployment pipeline |

## 📋 Services Overview

### Frontend Service (Vue.js)
- **Port**: 8080
- **Technology**: Vue.js 3, TypeScript, Pinia, Axios
- **Features**: Pizza browsing, cart management, order placement, order tracking
- **Endpoints**: Serves static content with client-side routing

### Backend Service (FastAPI)
- **Port**: 8000
- **Technology**: FastAPI, PyMongo, Pydantic
- **Features**: Pizza catalog API, order management, processing service integration
- **Endpoints**:
  - `GET /api/pizzas` - List pizzas
  - `POST /api/orders` - Create orders
  - `GET /api/orders/{id}` - Get order status
  - `GET /health` - Health check

### Processing Service (Go)
- **Port**: 8080  
- **Technology**: Go 1.21, Standard HTTP library
- **Features**: Delivery time calculation, order processing
- **Endpoints**:
  - `POST /api/process-order` - Process order with delivery estimation
  - `POST /api/estimate-delivery` - Standalone delivery estimation
  - `GET /health` - Health check

### Database (MongoDB)
- **Port**: 27017
- **Technology**: MongoDB latest
- **Collections**: `pizzas` (catalog), `orders` (customer orders)
- **Features**: Persistent storage with Azure File backup

## 🏃‍♂️ Quick Start

### Prerequisites
- [Azure Developer CLI (azd)](https://docs.microsoft.com/en-us/azure/developer/azure-developer-cli/)
- [Docker](https://www.docker.com/) (for local development)
- Azure subscription with Container Apps enabled

### Deploy to Azure
```bash
# Clone the repository
git clone <repository-url>
cd aca-example

# Initialize Azure Developer CLI
azd auth login
azd init

# Deploy to Azure Container Apps
azd up
```

### Local Development
```bash
# Start all services with Docker Compose
docker-compose -f docker-compose.test.yml up

# Or start individual services:

# Backend (requires Python 3.11+)
cd backend
pip install -r requirements.txt
python hello.py

# Processing Service (requires Go 1.21+) 
cd processing-service
go run main.go

# Frontend (requires Node.js 18+)
cd frontend
npm install
npm run dev
```

## 🍕 Sample Pizza Menu

The application includes 5 delicious pizza options:

1. **Margherita** ($12.99) - Classic tomato sauce, mozzarella, fresh basil
2. **Pepperoni** ($15.99) - Traditional pepperoni with mozzarella cheese  
3. **Hawaiian** ($16.99) - Ham and pineapple with mozzarella
4. **Quattro Stagioni** ($18.99) - Four seasons with varied seasonal toppings
5. **Meat Lovers** ($19.99) - Multiple meats with mozzarella cheese

## 📱 User Journey

1. **Browse**: Customer views pizza catalog on homepage
2. **Select**: Customer adds pizzas to cart with size/quantity
3. **Review**: Customer reviews cart and adjusts selections
4. **Checkout**: Customer provides delivery information
5. **Order**: System processes order and estimates delivery (15-45 minutes)
6. **Track**: Customer receives order confirmation and can track status

## 🔧 Configuration

### Environment Variables
Services communicate via environment variables with dynamic URL injection:

```bash
# Backend Service
MONGODB_CONNECTION_STRING=mongodb://mongodb:27017
PROCESSING_SERVICE_URL=http://processing-service:8080

# Processing Service  
BACKEND_URL=http://backend:8000

# Frontend Service
VITE_API_BASE_URL=http://backend:8000
```

### Service Discovery
The application uses a convention where container names become environment variable keys for service URLs, enabling dynamic service discovery in Azure Container Apps.

## 🧪 Testing

### Integration Tests
```bash
# Run complete integration test suite
python integration_test.py

# Run individual service tests
python unit_tests.py
```

### Manual Testing
```bash
# Test backend API
curl http://localhost:8000/api/pizzas
curl http://localhost:8000/health

# Test processing service
curl -X POST http://localhost:8080/api/estimate-delivery \
  -d '{"pizza_count": 2}' \
  -H "Content-Type: application/json"

# Test frontend
open http://localhost:3000
```

## 📊 Monitoring & Health Checks

All services include health check endpoints:
- **Backend**: `/health` - Returns service and database status
- **Processing Service**: `/health` - Returns service availability  
- **Frontend**: `/health/startup`, `/health/readiness` - Container health

Azure Container Apps uses these endpoints for:
- Service startup verification
- Load balancer health checks
- Auto-scaling decisions
- Failover detection

## 🔄 CI/CD Pipeline

The project uses Azure Developer CLI for deployment:

1. **Build**: Container images built from Dockerfiles
2. **Push**: Images pushed to Azure Container Registry
3. **Deploy**: Bicep templates provision infrastructure
4. **Configure**: Environment variables injected automatically
5. **Verify**: Health checks confirm successful deployment

## 📁 Project Structure

```
aca-example/
├── frontend/                 # Vue.js frontend application
│   ├── src/                 # Source code
│   ├── package.json         # Dependencies
│   └── Dockerfile           # Container build
├── backend/                 # FastAPI backend service
│   ├── hello.py            # Main application
│   ├── pyproject.toml      # Dependencies  
│   └── Dockerfile          # Container build
├── processing-service/      # Go processing service
│   ├── main.go             # Main application
│   ├── go.mod              # Dependencies
│   └── Dockerfile          # Container build
├── infra/                  # Infrastructure as code
│   ├── main.bicep          # Main infrastructure template
│   ├── app.bicep           # Container Apps configuration
│   └── containers-config.json # Service configuration
├── azure.yaml              # Azure Developer CLI configuration
├── docker-compose.test.yml # Local development environment
└── integration_test.py     # Integration test suite
```


## 📄 License

This project is open source and available under the [MIT License](LICENSE).


**Pizza Ordering App** - Demonstrating modern microservices architecture with Azure Container Apps 🍕








