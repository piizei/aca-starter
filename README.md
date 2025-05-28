# From Docker Compose / App Service to Azure Container Apps – Pizza Demo 🍕

A no-frills reference for teams that already know docker-compose or have been running multiple containers on **Azure App Service** and now want to switch to **Azure Container Apps (ACA)** with zero guess-work.

Did you know Docker compose support in Azure App Service is deprecated?

## Why Azure Container Apps instead of App Service?

| Docker-Compose / App Service | Azure Container Apps |
|------------------------------|----------------------|
| `docker-compose.yml`         | `infra/containers-config.json` |
| `ports: "3000:3000"`         | `"ingress": { "targetPort": 3000, "external": true }` |
| `environment:`               | `"env": [ { "name": "VAR", "value": "VAL" } ]` |
| Horizontal scaling (`--scale`, App Service Plan) | `"scaling": { "minReplicas": 1, "maxReplicas": n }` |
| Health-checks                | `"probes": [ ... ]` |
| Mount volumes                | `"volumes": [ { "storageType": "AzureFile", ... } ]` |

ACA sits on top of Kubernetes so you get:

* Revision-based deployments & traffic splitting
* Per-container autoscaling rules (CPU, HTTP, KEDA–style)
* Built-in Dapr, Env-level log analytics, managed identity, etc.

## Repository Layout

This project demonstrates JSON-based configuration approach to define containers, making it easier for developers familiar with Docker Compose to manage deployments.

## Quick Start (local)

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

## Quick Start (Azure)

```bash
# Deploy using azd
azd up

# Or deploy manually with specific parameters
az deployment sub create \
  --template-file main.bicep \
  --parameters @main.parameters.dev.json \
  --location eastus
```

## Why not just ADZ  init?
You know AZD can create the infra (terraform/bicep) for you? You dont actually have use this repo for that. But there are pros/cons. The AZD init created infra is not as dynamic (can be good or bad), and its not as hardened as this (again can be good/bad).

## Migration Workflow

1. **Translate docker-compose.yml** → copy each service into `infra/containers-config.json` using the mapping table above.  
2. **Optional**: remove the old `image` parameter in `azure.yaml`; the JSON file is now the single source of truth.  
3. **Validate** the Bicep templates:  
   ```bash
   az bicep build --file infra/main.bicep
   ```  
4. **Deploy**:  
   ```bash
   azd up         # one-shot provision & deploy  
   # or  
   az deployment sub create \
     --template-file infra/main.bicep \
     --parameters @infra/main.parameters.json \
     --location <region>
   ```  
5. **Iterate**: edit the JSON, run `azd deploy`, ACA rolls out a new revision automatically.

## Rule-Based Routing 🚏

ACA has rule-based routing, so no need to deploy nginx reverse-proxy container (but you can if you really want to).

The application uses a single public endpoint with **path-based routing** configured in `infra/routing-config.json`.

Example excerpt:
```json
{
  "httpRouteConfig": {
    "name": "pizza",
    "rules": [
      { "routes": [ { "match": { "prefix": "/api" } } ],
        "targets": [ { "containerApp": "backend" } ] },
      { "routes": [ { "match": { "prefix": "/" } } ],
        "targets": [ { "containerApp": "frontend" } ] }
    ]
  }
}
```

How it works  
* `/<anything>` → `frontend` (Vue SPA)  
* `/api/*` → `backend` (FastAPI)  
* Additional rules can forward traffic to any other Container App without exposing them to the internet (no CORS!).  
* When `azd up` runs, the `httpRouting.bicep` module attaches these rules to the ACA environment.

To add a new path:

1. Append a rule under `rules` with `match.prefix` and `targets.containerApp`.  
2. Redeploy (`azd deploy`) – no DNS change required.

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
