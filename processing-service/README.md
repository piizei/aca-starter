# Processing Service

A simple Go microservice that provides HTTP endpoints for processing operations.

## Features

- **Hello Endpoint**: Returns a greeting message with service information
- **Health Check**: Provides service health status
- **Root Endpoint**: Returns service metadata and available endpoints

## Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | `/` | Service information and available endpoints |
| GET | `/hello` | Hello greeting with timestamp |
| GET | `/health` | Health check endpoint |

## Running Locally

### Prerequisites
- Go 1.21 or later

### Run with Go
```bash
go run main.go
```

### Build and Run
```bash
go build -o processing-service
./processing-service
```

The service will start on port 8080 by default. You can override this by setting the `PORT` environment variable.

## Docker

### Build Image
```bash
docker build -t processing-service .
```

### Run Container
```bash
docker run -p 8080:8080 processing-service
```

### Run with Custom Port
```bash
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
