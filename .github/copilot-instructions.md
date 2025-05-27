## Repository Guide
This repository contains a microservices pizza ordering application. It supports:
- Local development with Docker Compose
- Deployment to Azure Container Apps (azd)

The infrastructure is defined using Bicep templates and JSON configuration files, making it easy to manage and deploy services.

### Services
- **frontend**: Vue.js client (TypeScript, Vite)
- **backend**: FastAPI API service (Python 3.11)
- **processing-service**: Go-based order processor
- **database**: MongoDB
- **infrastructure**: Bicep templates & Azure Developer CLI (azd)

### Directory Structure
```
frontend/               Vue.js client application
backend/                FastAPI API service
processing-service/     Go order processor
infra/                  Bicep templates & configs
azure.yaml              Azure Developer CLI settings
docker-compose.test.yml Local Docker Compose setup
README.md               Project overview & quick start
Architecture.md         Architecture guide & features
Plan.md                 Development plan & notes
```

### Quick Start
**Local development**
```bash
docker-compose -f docker-compose.test.yml up
```
- Frontend:  http://localhost:3000
- Backend:   http://localhost:8000
- Processor: http://localhost:8080

**Azure deployment**
```bash
azd auth login
azd init
azd up
```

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
