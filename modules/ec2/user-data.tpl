#!/bin/bash

# CI/CD Health Dashboard Deployment Script via Terraform
# This script is executed as user data when the EC2 instance starts

set -e

# Variables from Terraform
PROJECT_NAME="${project_name}"
APP_PORT="8000"
FRONTEND_PORT="80"
GITHUB_REPO="${github_repo}"
GITHUB_TOKEN="${github_token}"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Logging function
log() {
    echo -e "$${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1$${NC}" | tee -a /var/log/deployment.log
}

error() {
    echo -e "$${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $1$${NC}" | tee -a /var/log/deployment.log
}

# Start deployment
log "Starting CI/CD Health Dashboard deployment..."

# Update system packages
log "Updating system packages..."
apt-get update -y
apt-get upgrade -y

# Install required packages
log "Installing required packages..."
apt-get install -y \
    curl \
    wget \
    git \
    unzip \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    gnupg \
    lsb-release \
    nginx

# Install Docker
log "Installing Docker..."
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Start and enable Docker
systemctl start docker
systemctl enable docker

# Add ubuntu user to docker group
usermod -aG docker ubuntu

# Install Docker Compose (standalone)
log "Installing Docker Compose..."
DOCKER_COMPOSE_VERSION="2.23.0"
curl -L "https://github.com/docker/compose/releases/download/v$${DOCKER_COMPOSE_VERSION}/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
ln -sf /usr/local/bin/docker-compose /usr/bin/docker-compose

# Create application directory
log "Creating application directory..."
mkdir -p /opt/$${PROJECT_NAME}
cd /opt/$${PROJECT_NAME}

# Clone the application repository
log "Cloning application repository..."
if [ ! -z "$${GITHUB_TOKEN}" ] && [ ! -z "$${GITHUB_REPO}" ]; then
    git clone https://$${GITHUB_TOKEN}@github.com/$${GITHUB_REPO}.git .
else
    # Fallback: create application structure manually
    log "Creating application structure manually..."
    mkdir -p backend/app frontend worker scripts
fi

# Create environment file
log "Creating environment file..."
cat > .env << EOF
# Application Configuration
APP_PORT=$${APP_PORT}
FRONTEND_PORT=$${FRONTEND_PORT}
DEBUG=false
ENVIRONMENT=production

# Storage Configuration (file-based for no-database mode)
DATA_STORAGE=file
DATA_DIR=/opt/$${PROJECT_NAME}/data

# GitHub Configuration
GITHUB_TOKEN=$${GITHUB_TOKEN}
GITHUB_WEBHOOK_SECRET=terraform-deployed-secret

# Email Configuration (optional)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USER=cicd-dashboard@example.com
SMTP_PASSWORD=app-password
EMAIL_FROM=cicd-dashboard@example.com
EMAIL_TO=admin@example.com
EOF

# Create data directory for file storage
mkdir -p data

# Create Docker Compose configuration
log "Creating Docker Compose configuration..."
cat > docker-compose.yml << 'EOF'
version: '3.8'

services:
  backend:
    build:
      context: .
      dockerfile: backend.Dockerfile
    ports:
      - "8000:8000"
    environment:
      - DATA_STORAGE=file
      - DATA_DIR=/app/data
      - DEBUG=false
      - ENVIRONMENT=production
    env_file:
      - .env
    volumes:
      - ./logs:/app/logs
      - ./data:/app/data
      - ./backend:/app
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8000/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  frontend:
    image: nginx:alpine
    ports:
      - "80:80"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
      - ./frontend:/usr/share/nginx/html:ro
    restart: unless-stopped
    depends_on:
      - backend

  worker:
    build:
      context: .
      dockerfile: backend.Dockerfile
    command: python worker/run_scheduler.py
    environment:
      - DATA_STORAGE=file
      - DATA_DIR=/app/data
    env_file:
      - .env
    volumes:
      - ./logs:/app/logs
      - ./data:/app/data
      - ./worker:/app/worker
      - ./backend:/app/backend
    restart: unless-stopped
    depends_on:
      - backend

volumes:
  app_logs:
  app_data:
EOF

# Create backend Dockerfile
log "Creating backend Dockerfile..."
cat > backend.Dockerfile << 'EOF'
FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first for better Docker layer caching
COPY backend/requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY backend/ ./
COPY worker/ ./worker/

# Create logs directory
RUN mkdir -p logs

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Run the application
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]
EOF

# Create Nginx configuration
log "Creating Nginx configuration..."
cat > nginx.conf << 'EOF'
events {
    worker_connections 1024;
}

http {
    include       /etc/nginx/mime.types;
    default_type  application/octet-stream;

    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';

    access_log /var/log/nginx/access.log main;
    error_log /var/log/nginx/error.log;

    sendfile on;
    keepalive_timeout 65;

    # Gzip compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css text/xml text/javascript application/javascript application/xml+rss application/json;

    upstream backend {
        server backend:8000;
    }

    server {
        listen 80;
        server_name _;

        # Frontend static files
        location / {
            root /usr/share/nginx/html;
            index index.html;
            try_files $uri $uri/ /index.html;
        }

        # API endpoints
        location /api/ {
            proxy_pass http://backend/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_redirect off;
        }

        # Health check endpoint
        location /health {
            proxy_pass http://backend/health;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # GitHub webhooks
        location /webhooks/ {
            proxy_pass http://backend/webhooks/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
    }
}
EOF

# Copy application files if they exist in the repository
if [ -d "cicd-health-dashboard" ]; then
    log "Copying application files from cloned repository..."
    cp -r cicd-health-dashboard/* ./
fi

# Set proper permissions
log "Setting permissions..."
chown -R ubuntu:ubuntu /opt/$${PROJECT_NAME}
chmod +x /opt/$${PROJECT_NAME}/*.sh 2>/dev/null || true

# Create systemd service
log "Creating systemd service..."
cat > /etc/systemd/system/$${PROJECT_NAME}.service << EOF
[Unit]
Description=$${PROJECT_NAME} Application
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/opt/$${PROJECT_NAME}
ExecStart=/usr/local/bin/docker-compose up -d --build
ExecStop=/usr/local/bin/docker-compose down
ExecReload=/usr/local/bin/docker-compose restart
TimeoutStartSec=300
User=ubuntu
Group=ubuntu

[Install]
WantedBy=multi-user.target
EOF

# Enable and start the service
log "Enabling and starting application service..."
systemctl daemon-reload
systemctl enable $${PROJECT_NAME}

# Wait for Docker to be fully ready
sleep 10

# Start the application
log "Starting the application..."
cd /opt/$${PROJECT_NAME}
sudo -u ubuntu docker-compose up -d --build

# Create a simple health check script
log "Creating health check script..."
cat > /opt/$${PROJECT_NAME}/health-check.sh << 'EOF'
#!/bin/bash
echo "Checking application health..."
curl -f http://localhost/health || echo "Backend health check failed"
curl -f http://localhost/ || echo "Frontend health check failed"
docker-compose ps
EOF
chmod +x /opt/$${PROJECT_NAME}/health-check.sh

# Create deployment info
log "Creating deployment info..."
cat > /opt/$${PROJECT_NAME}/deployment-info.json << EOF
{
    "deployment_time": "$(date -Iseconds)",
    "project_name": "$${PROJECT_NAME}",
    "storage_type": "file",
    "app_port": "$${APP_PORT}",
    "frontend_port": "$${FRONTEND_PORT}",
    "docker_version": "$(docker --version)",
    "docker_compose_version": "$(docker-compose --version)"
}
EOF

# Final status check
sleep 30
log "Performing final health check..."
/opt/$${PROJECT_NAME}/health-check.sh

log "Deployment completed successfully!"
log "Application should be available at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)"
log "Logs location: /var/log/deployment.log"
log "Application directory: /opt/$${PROJECT_NAME}"

# Signal completion
echo "DEPLOYMENT_COMPLETE" > /tmp/deployment-status
