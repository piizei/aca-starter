# Build stage
FROM mcr.microsoft.com/devcontainers/javascript-node:dev-22 AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci

# Copy source files
COPY . .

# Build the frontend application
RUN npm run build

# Production stage
# 22 is not yet available as distroless from mcr
FROM mcr.microsoft.com/devcontainers/javascript-node:1.1.4-22

WORKDIR /app

COPY package*.json ./
COPY server.js ./

RUN npm ci --omit=dev

# Copy built frontend assets
COPY --from=builder /app/dist /app/dist

# Expose port 8080
EXPOSE 3000

# Start the GraphQL server
CMD ["node", "server.js"]
