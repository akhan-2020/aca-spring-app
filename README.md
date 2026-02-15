# ACA Spring App

A Spring Boot REST API application deployed to Azure Container Apps with infrastructure-as-code using Bicep.

## Technology Stack

- **Java**: 21 (LTS)
- **Framework**: Spring Boot 4.0
- **Build Tool**: Maven
- **Deployment**: Azure Container Apps
- **Infrastructure**: Bicep templates
- **Deployment Tool**: Azure Developer CLI (azd)

## Prerequisites

- [Java 21](https://adoptium.net/) or higher
- [Maven](https://maven.apache.org/) (or use included Maven Wrapper)
- [Docker](https://www.docker.com/get-started) (optional, for local container testing)
- [Azure CLI](https://docs.microsoft.com/cli/azure/install-azure-cli)
- [Azure Developer CLI (azd)](https://learn.microsoft.com/azure/developer/azure-developer-cli/install-azd)
- Active Azure subscription
- Git

## Local Development

### Build the Application

```bash
./mvnw clean package
```

### Run Locally

```bash
./mvnw spring-boot:run
```

The application will start on http://localhost:8080

### Test the Endpoint

```bash
curl http://localhost:8080/
```

Expected response: `Hello world from azure`

### Health Check

```bash
curl http://localhost:8080/actuator/health
```

### Run Tests

```bash
# Run all tests
./mvnw test

# Run a specific test class
./mvnw test -Dtest=YourTestClass

# Run a specific test method
./mvnw test -Dtest=YourTestClass#testMethod
```

### Build Docker Image (Optional)

```bash
docker build -t aca-spring-app .
docker run -p 8080:8080 aca-spring-app
```

## Azure Deployment

This project uses Azure Developer CLI (azd) for streamlined deployment.

### First-Time Setup

1. **Login to Azure**:
   ```bash
   az login
   azd auth login
   ```

2. **Initialize azd environment**:
   ```bash
   azd env new dev
   ```
   
   You'll be prompted for:
   - Environment name (e.g., `dev`)
   - Azure subscription
   - Azure region (e.g., `westus2`)

3. **Deploy infrastructure and application**:
   ```bash
   azd up
   ```
   
   This command will:
   - Provision Azure resources (Container Registry, Container Apps Environment, Container App)
   - Build and push the Docker image
   - Deploy the application

### Subsequent Deployments

After the initial deployment, you can use:

```bash
# Deploy only application changes (faster)
azd deploy

# Update infrastructure and deploy
azd up

# Provision/update infrastructure only
azd provision
```

### Access the Application

After deployment, azd will output the application URL:

```
CONTAINER_APP_URL: https://<your-app>.azurecontainerapps.io
```

Test it:
```bash
curl https://<your-app>.azurecontainerapps.io/
```

### View Logs

```bash
# Stream logs
az containerapp logs show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --follow

# View recent logs
az containerapp logs show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --tail 100
```

## Infrastructure

The infrastructure is defined using Bicep templates in the `infrastructure/` directory:

```
infrastructure/
├── main.bicep                  # Main orchestrator
├── abbreviations.json          # Azure resource abbreviations
├── modules/
│   ├── acr.bicep              # Azure Container Registry
│   ├── environment.bicep       # Container Apps Environment
│   └── containerapp.bicep      # Container App definition
└── parameters/
    └── dev.bicepparam          # Development environment parameters
```

### Resources Created

- **Resource Group**: `rg-aca-spring-app-dev`
- **Container Registry**: `acr<uniqueid>` (Basic SKU)
- **Log Analytics Workspace**: For Container Apps logging
- **Container Apps Environment**: Managed environment for container apps
- **Container App**: Running the Spring Boot application
  - Min replicas: 1
  - Max replicas: 3
  - CPU: 0.5 cores
  - Memory: 1 GB
  - Health probes configured for `/actuator/health`

## Project Structure

```
.
├── src/
│   ├── main/
│   │   ├── java/
│   │   │   └── com/example/aca/
│   │   │       ├── AcaSpringAppApplication.java
│   │   │       └── HelloController.java
│   │   └── resources/
│   │       └── application.yml
│   └── test/
│       └── java/
├── infrastructure/              # Bicep templates
├── Dockerfile                   # Multi-stage Docker build
├── pom.xml                      # Maven configuration
├── azure.yaml                   # Azure Developer CLI configuration
└── README.md
```

## API Endpoints

- `GET /` - Returns "Hello world from azure"
- `GET /actuator/health` - Health check endpoint
- `GET /actuator/health/liveness` - Liveness probe
- `GET /actuator/health/readiness` - Readiness probe
- `GET /actuator/info` - Application information

## Cleanup

To delete all Azure resources:

```bash
azd down
```

This will remove:
- The resource group and all contained resources
- Local azd environment configuration

## Troubleshooting

### Check Container App Status

```bash
az containerapp show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --query "properties.{provisioningState:provisioningState,runningStatus:runningStatus,fqdn:configuration.ingress.fqdn}"
```

### View Revision Status

```bash
az containerapp revision list \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --output table
```

### Common Issues

1. **Build fails**: Ensure Java 21 is installed: `java -version`
2. **Docker build fails**: Check Dockerfile syntax and ensure all files are present
3. **Deployment fails**: Verify Azure login: `az account show`
4. **App not accessible**: Check ingress configuration and firewall rules

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License.
