# Pizza with Azure Container Apps

This project demonstrates JSON-based configuration approach to define containers, making it easier for developers familiar with Docker Compose to manage deployments.

## Quick Start

Check out the infra-code in the infra folder.

### 1. Configure Containers

Edit `containers-config.json` to define your container applications:

```json
{
  "containerApps": {
    "frontend": {
      "image": "",
      "targetPort": 8080,
      "ingress": {
        "external": true
      }
    },
    "backend": {
      "image": "",
      "targetPort": 8080,
      "ingress": {
        "external": false
      }
    }
  }
}
```

### 2. Deploy

```bash
# Deploy using azd
azd up

# Or deploy manually with specific parameters
az deployment sub create \
  --template-file main.bicep \
  --parameters @main.parameters.dev.json \
  --location eastus
```

### 3. Update Containers

To add, remove, or modify containers:

1. Edit `containers-config.json`
2. Run `azd deploy` or redeploy the Bicep template
3. The infrastructure will automatically update

## Configuration Files

- **`containers-config.json`** - Main container configuration
- **`CONTAINERS-CONFIG.md`** - Detailed documentation on configuration options
- **`main.parameters.dev.json`** - Example parameter file showing how to pass container config
- **`main.bicep`** - Main infrastructure template
- **`app.bicep`** - Container Apps specific resources

## Key Features

- **Dynamic Container Management**: Add/remove containers by editing JSON
- **Default Values**: Sensible defaults reduce configuration overhead
- **Docker Compose Migration**: Similar structure to docker-compose.yml
- **Environment Specific**: Different configs for dev/staging/prod
- **Backward Compatible**: Existing image parameters still work

## Container Configuration

See `CONTAINERS-CONFIG.md` for complete documentation on:
- Container properties (ingress, scaling, resources, etc.)
- Default values and inheritance
- Health check probes
- Environment variables
- Volume mounts
- Migration from Docker Compose

## Examples

### Public Web Frontend
```json
"frontend": {
  "image": "myapp/frontend:latest",
  "targetPort": 3000,
  "ingress": {
    "external": true,
    "corsPolicy": {
      "allowedOrigins": ["*"]
    }
  },
  "scaling": {
    "maxReplicas": 5
  }
}
```

### Internal API Service
```json
"api": {
  "image": "myapp/api:latest",
  "targetPort": 8080,
  "ingress": {
    "external": false
  },
  "scaling": {
    "maxReplicas": 3,
    "rules": [
      {
        "name": "cpu-scaling",
        "custom": {
          "type": "cpu",
          "metadata": {
            "type": "Utilization",
            "value": "70"
          }
        }
      }
    ]
  }
}
```

### Database with Storage
```json
"database": {
  "image": "postgres:15",
  "targetPort": 5432,
  "scaling": {
    "minReplicas": 1,
    "maxReplicas": 1
  },
  "volumes": [
    {
      "name": "db-data",
      "storageType": "AzureFile",
      "storageName": "database-storage",
      "mountPath": "/var/lib/postgresql/data"
    }
  ]
}
```

## Troubleshooting

### Template Compilation
```bash
# Check for syntax errors
az bicep build --file main.bicep
```

### Deployment Validation
```bash
# Validate without deploying
az deployment sub validate \
  --template-file main.bicep \
  --parameters @main.parameters.dev.json \
  --location eastus
```

### Container Logs
```bash
# View container logs
azd logs

# Or using az cli
az containerapp logs show \
  --name <container-name> \
  --resource-group <resource-group>
```

## Testing and Validation

### Template Validation
Before deploying, you can validate your configuration:

```bash
# Validate the template syntax
az bicep build --file main.bicep

# Validate the deployment (without actually deploying)
az deployment sub validate \
  --location eastus \
  --template-file main.bicep \
  --parameters main.parameters.dev.json
```

### What Gets Validated
- ✅ Bicep template syntax and compilation
- ✅ Resource dependencies and references
- ✅ Parameter validation and type checking
- ✅ JSON container configuration parsing
- ✅ Image override logic
- ✅ Dynamic container processing

### Common Issues
- **Missing Required Parameters**: Ensure all required parameters are provided in your parameter file
- **Image References**: Make sure container images exist and are accessible
- **Networking**: Verify subnet configurations don't conflict
- **Resource Names**: Check that generated resource names don't exceed Azure limits
