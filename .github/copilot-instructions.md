# Copilot Instructions

## Project Overview

Java Spring Boot application designed for deployment to Azure Container Apps with Bicep-based infrastructure.

## Technology Stack

- **Java**: 17 or higher (prefer LTS: 17, 21)
- **Framework**: Spring Boot 4.x
- **Build Tool**: Maven with wrapper (`mvnw`)
- **Deployment**: Azure Container Apps
- **Infrastructure**: Bicep templates

## Build, Test, and Run

```bash
# Build the project
./mvnw clean package

# Run locally
./mvnw spring-boot:run

# Run a single test class
./mvnw test -Dtest=YourTestClass

# Run a specific test method
./mvnw test -Dtest=YourTestClass#testMethod

# Build Docker image
./mvnw spring-boot:build-image
```

## Infrastructure Deployment

Expected Bicep structure:
```
infrastructure/
├── main.bicep              # Entry point
├── modules/
│   ├── containerapp.bicep  # Container App definition
│   ├── acr.bicep          # Container Registry
│   └── environment.bicep   # Container Apps Environment
└── parameters/
    ├── dev.bicepparam
    └── prod.bicepparam
```

Deploy commands:
```bash
# Deploy infrastructure
az deployment group create \
  --template-file infrastructure/main.bicep \
  --parameters infrastructure/parameters/dev.bicepparam

# Update container app with new image
az containerapp update \
  --name <app-name> \
  --resource-group <rg-name> \
  --image <acr-name>.azurecr.io/<image>:<tag>
```

## Key Conventions

### Code Organization
- Use **package-by-feature** over package-by-layer
- Keep controllers thin; business logic belongs in services
- Use constructor injection (not field injection)

### Configuration
- Prefer `application.yml` over `application.properties`
- Use `@ConfigurationProperties` for type-safe configuration
- Never commit secrets; use Azure Key Vault references in Bicep

### Java Version
Define explicitly in `pom.xml`:
```xml
<properties>
  <java.version>21</java.version>
</properties>
```

### Container Images
- Use multi-stage builds
- Base images: `eclipse-temurin:17-jre-alpine` or `eclipse-temurin:21-jre-alpine`
- Use Spring Boot layered JARs for better caching
- Run as non-root user

### Azure Container Apps
- **Always use Bicep** for infrastructure (not Portal or CLI)
- Configure health probes (liveness, readiness, startup)
- Use managed identity for Azure service access
- Enable HTTPS-only ingress
- Set resource limits in Bicep definitions

### Testing
- Use Testcontainers for integration tests with dependencies
- Write integration tests for critical paths

### Maven
- Use Maven Wrapper (`mvnw`) for consistent builds
- Keep dependencies minimal and up-to-date
- Use `<dependencyManagement>` for version consistency
