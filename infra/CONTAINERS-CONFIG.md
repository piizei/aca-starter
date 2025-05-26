# Container Apps Configuration

This project uses a JSON-based configuration approach to define Azure Container Apps, making it easier for developers familiar with Docker Compose to manage container deployments.

## Configuration File: `containers-config.json`

The `containers-config.json` file defines all your container applications and their settings. This approach provides:

- **Familiar Structure**: Similar to docker-compose.yml but for Azure Container Apps
- **Default Values**: Sensible defaults reduce configuration overhead
- **Dynamic Deployment**: Add/remove containers by editing the JSON file
- **Environment-Specific Overrides**: Different configurations for dev/staging/prod

## Configuration Structure

### Container Definition

Each container in the `containerApps` section supports the following properties:

```json
{
  "containerApps": {
    "your-service-name": {
      "image": "your-image:tag",           // Container image (required)
      "targetPort": 8080,                 // Port your app listens on
      "ingress": {
        "external": true,                 // Public (true) or internal (false) access
        "allowInsecure": false,           // Allow HTTP (dev only)
        "corsPolicy": {                   // CORS configuration
          "allowedOrigins": ["*"],
          "allowedMethods": ["*"],
          "allowedHeaders": ["*"],
          "allowCredentials": true
        }
      },
      "scaling": {
        "minReplicas": 1,                // Minimum number of instances
        "maxReplicas": 3,                // Maximum number of instances
        "rules": [                       // Custom scaling rules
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
      },
      "resources": {
        "cpu": "1.0",                    // CPU allocation (cores)
        "memory": "2Gi"                  // Memory allocation
      },
      "probes": [                        // Health check probes
        {
          "type": "Startup",             // Startup, Readiness, or Liveness
          "httpGet": {
            "path": "/health/startup",
            "port": 8080,
            "scheme": "HTTP"
          },
          "failureThreshold": 3,
          "initialDelaySeconds": 10,
          "periodSeconds": 50,
          "timeoutSeconds": 10
        }
      ],
      "env": [                          // Environment variables
        {
          "name": "NODE_ENV",
          "value": "production"
        }
      ],
      "volumes": [                      // Volume mounts (optional)
        {
          "name": "data-volume",
          "storageType": "AzureFile",
          "storageName": "shared-storage",
          "mountPath": "/app/data"
        }
      ]
    }
  }
}
```

### Default Values

The `defaults` section provides fallback values for any properties not specified in individual container definitions. This reduces configuration duplication:

```json
{
  "defaults": {
    "ingress": {
      "external": false,              // Most services are internal by default
      "allowInsecure": false
    },
    "scaling": {
      "minReplicas": 1,
      "maxReplicas": 1
    },
    "resources": {
      "cpu": "1.0",
      "memory": "2Gi"
    }
  }
}
```

## Common Patterns

### Web Frontend (Public Access)
```json
"frontend": {
  "image": "",
  "targetPort": 3000,
  "ingress": {
    "external": true,              // Public access
    "corsPolicy": {
      "allowedOrigins": ["*"]
    }
  },
  "scaling": {
    "maxReplicas": 5               // Scale for traffic
  }
}
```

### API Service (Internal)
```json
"api": {
  "image": "",
  "targetPort": 8080,
  "ingress": {
    "external": false              // Internal only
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

### Background Worker (No Ingress)
```json
"worker": {
  "image": "",
  "scaling": {
    "minReplicas": 2,
    "maxReplicas": 10
  },
  "env": [
    {
      "name": "WORKER_TYPE",
      "value": "background"
    }
  ]
}
```

### Database with Persistent Storage
```json
"database": {
  "image": "postgres:15",
  "targetPort": 5432,
  "scaling": {
    "minReplicas": 1,
    "maxReplicas": 1              // Databases typically don't scale horizontally
  },
  "volumes": [
    {
      "name": "db-data",
      "storageType": "AzureFile",
      "storageName": "database-storage",
      "mountPath": "/var/lib/postgresql/data"
    }
  ],
  "env": [
    {
      "name": "POSTGRES_DB",
      "value": "myapp"
    }
  ]
}
```

## Deployment Workflow

1. **Edit Configuration**: Modify `containers-config.json` to add/remove/update containers
2. **Validate**: The Bicep template validates the configuration and applies defaults
3. **Deploy**: Run `azd up` or `azd provision` to deploy changes
4. **Monitor**: Use `azd logs` to check application health

## Environment-Specific Configurations

You can create environment-specific configuration files:

- `containers-config.dev.json` - Development settings
- `containers-config.staging.json` - Staging settings  
- `containers-config.prod.json` - Production settings

Update the Bicep parameter to point to the appropriate file for each environment.

## Migration from Docker Compose

If you have a `docker-compose.yml`, here's how to migrate:

| Docker Compose | Container Apps Config |
|----------------|----------------------|
| `ports: ["3000:3000"]` | `"targetPort": 3000, "ingress": {"external": true}` |
| `environment:` | `"env": [{"name": "VAR", "value": "val"}]` |
| `volumes:` | `"volumes": [{"name": "vol", "mountPath": "/path"}]` |
| `deploy.replicas: 3` | `"scaling": {"minReplicas": 3, "maxReplicas": 3}` |
| `deploy.resources.limits` | `"resources": {"cpu": "1.0", "memory": "2Gi"}` |
| `healthcheck:` | `"probes": [{"type": "Liveness", ...}]` |

## Tips

- **Start Simple**: Begin with minimal configuration and add complexity as needed
- **Use Defaults**: Leverage the defaults section to reduce repetition
- **Health Checks**: Always implement health check endpoints in your applications
- **Resource Limits**: Set appropriate CPU/memory limits to prevent resource contention
- **Scaling Rules**: Consider your application's scaling patterns when setting rules
- **Security**: Keep `external: false` for internal services to improve security
