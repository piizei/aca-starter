A modern microservices-based pizza ordering application built with Azure Container Apps, featuring a Vue.js frontend, FastAPI backend, Go processing service, and MongoDB database.
Demonstrates also how to migrate from docker-compose to Azure Container Apps using azd.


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
