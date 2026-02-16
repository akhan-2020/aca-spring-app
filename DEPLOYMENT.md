# Azure Container Apps Deployment Guide

Complete guide for deploying the Spring Boot application to Azure Container Apps, including both automated (azd) and manual deployment methods.

## Quick Reference

- **Resource Group**: `rg-aca-spring-app-dev`
- **Container Registry**: Auto-generated (e.g., `acrx5t56y7ngevqk.azurecr.io`)
- **Container App Name**: `aca-spring-app`
- **Region**: `westus2`

## Prerequisites

- [Azure CLI](https://docs.microsoft.com/cli/azure/install-azure-cli) installed
- [Azure Developer CLI (azd)](https://learn.microsoft.com/azure/developer/azure-developer-cli/install-azd) installed (optional, for automated deployment)
- Active Azure subscription
- Docker installed (only if building locally)

## Method 1: Automated Deployment with Azure Developer CLI (azd)

### Step 1: Login to Azure

```bash
az login
azd auth login
```

### Step 2: Initialize Environment

```bash
azd env new dev
azd env set AZURE_LOCATION westus2
```

### Step 3: Deploy Everything

```bash
azd up
```

This single command will:
- Provision all Azure resources (ACR, Container Apps Environment, Container App)
- Build the Docker image  
- Push to Azure Container Registry
- Deploy the application

### Step 4: Get the Application URL

```bash
azd env get-values | grep CONTAINER_APP_URL
```

Or:

```bash
az containerapp show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --query "properties.configuration.ingress.fqdn" -o tsv
```

### Subsequent Deployments

```bash
# Deploy code changes only (faster)
azd deploy

# Update infrastructure and deploy
azd up

# Update infrastructure only
azd provision
```

---

## Method 2: Manual Deployment with Azure CLI

Use this method if you prefer more control or azd is not available.

### Step 1: Login to Azure

```bash
az login
```

Select your subscription if you have multiple:

```bash
az account list -o table
az account set --subscription "<subscription-id>"
```

### Step 2: Deploy Infrastructure

```bash
# Deploy the Bicep template
az deployment sub create \
  --name aca-spring-app-deployment \
  --location westus2 \
  --template-file infra/main.bicep \
  --parameters environmentName=dev location=westus2 appName=aca-spring-app
```

This creates:
- Resource group: `rg-aca-spring-app-dev`
- Azure Container Registry (Basic SKU)
- Log Analytics Workspace
- Container Apps Environment
- Container App (with placeholder nginx image)

### Step 3: Get the Container Registry Name

```bash
ACR_NAME=$(az acr list -g rg-aca-spring-app-dev --query "[0].name" -o tsv)
echo "Container Registry: ${ACR_NAME}"
```

### Step 4: Build and Push Container Image (using ACR Build)

**Option A: Build in Azure (Recommended - no local Docker required)**

```bash
az acr build \
  --registry $ACR_NAME \
  --image aca-spring-app:latest \
  --image aca-spring-app:v1 \
  .
```

**Option B: Build Locally and Push**

```bash
# Login to ACR
az acr login --name $ACR_NAME

# Build image
docker build -t ${ACR_NAME}.azurecr.io/aca-spring-app:latest .

# Push image
docker push ${ACR_NAME}.azurecr.io/aca-spring-app:latest
```

### Step 5: Update Container App with the New Image

```bash
az containerapp update \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --image ${ACR_NAME}.azurecr.io/aca-spring-app:latest
```

### Step 6: Get the Application URL

```bash
az containerapp show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --query "properties.configuration.ingress.fqdn" -o tsv
```

Save this FQDN - this is your application's public URL.

---

## Testing the Deployment

### Test the Hello World Endpoint

```bash
# Replace with your actual FQDN from the previous step
FQDN="aca-spring-app.XXXXXXX.westus2.azurecontainerapps.io"

# Test the root endpoint
curl https://$FQDN/
# Expected output: Hello world from azure
```

### Test Health Endpoints

```bash
# Overall health
curl https://$FQDN/actuator/health

# Liveness probe
curl https://$FQDN/actuator/health/liveness

# Readiness probe
curl https://$FQDN/actuator/health/readiness

# Application info
curl https://$FQDN/actuator/info
```

### View the Application in Browser

```bash
# Open in default browser (macOS)
open https://$FQDN

# Or (Linux)
xdg-open https://$FQDN
```

---

## Monitoring and Troubleshooting

### View Application Logs

```bash
# Stream live logs
az containerapp logs show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --follow

# View last 100 log lines
az containerapp logs show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --tail 100
```

### Check Container App Status

```bash
az containerapp show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --query "properties.{provisioningState:provisioningState,runningStatus:runningStatus,fqdn:configuration.ingress.fqdn}"
```

### List All Revisions

```bash
az containerapp revision list \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --output table
```

### Check Resource Status

```bash
az resource list \
  --resource-group rg-aca-spring-app-dev \
  --output table
```

### View Metrics in Azure Portal

```bash
# Get the Azure Portal URL for the container app
az containerapp show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --query "id" -o tsv | \
  xargs -I {} echo "https://portal.azure.com/#@/resource{}/overview"
```

---

## Updating the Application

### Deploy a Code Change

1. Make your code changes
2. Rebuild and push the image:

```bash
# Get ACR name
ACR_NAME=$(az acr list -g rg-aca-spring-app-dev --query "[0].name" -o tsv)

# Build in Azure
az acr build \
  --registry $ACR_NAME \
  --image aca-spring-app:latest \
  --image aca-spring-app:v2 \
  .

# Update the container app
az containerapp update \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --image ${ACR_NAME}.azurecr.io/aca-spring-app:latest
```

### Scale the Application

```bash
# Scale to specific replica count
az containerapp update \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --min-replicas 2 \
  --max-replicas 5
```

### Update Environment Variables

```bash
az containerapp update \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --set-env-vars "SPRING_PROFILES_ACTIVE=prod" "LOG_LEVEL=INFO"
```

---

## Cleanup / Delete Resources

### Option 1: Delete Resource Group (Everything)

```bash
az group delete --name rg-aca-spring-app-dev --yes --no-wait
```

### Option 2: Using azd

```bash
azd down
```

### Verify Deletion

```bash
az group list --query "[?starts_with(name, 'rg-aca')].name" -o table
```

---

## Cost Optimization

### Check Current Costs

```bash
# View costs for the resource group
az consumption usage list \
  --start-date $(date -u -d '30 days ago' '+%Y-%m-%d') \
  --end-date $(date -u '+%Y-%m-%d')
```

### Tips to Reduce Costs

1. **Scale down when not in use**:
   ```bash
   az containerapp update \
     --name aca-spring-app \
     --resource-group rg-aca-spring-app-dev \
     --min-replicas 0 \
     --max-replicas 1
   ```

2. **Use consumption-based pricing**: Container Apps automatically scales to zero when no traffic

3. **Delete when not needed**: Run `az group delete` to remove all resources

4. **Use Basic SKU for ACR**: Already configured in our Bicep template

---

## Common Issues and Solutions

### Issue: Container App shows "Unavailable"

**Solution**: Check if the container is running:
```bash
az containerapp revision list \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --query "[].{Name:name,Active:properties.active,Health:properties.healthState}" -o table
```

### Issue: Cannot update container app - "Operation in progress"

**Solution**: Wait for the previous operation to complete:
```bash
# Check status
az containerapp show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --query "properties.provisioningState" -o tsv

# Wait a few minutes and retry
```

### Issue: Image pull errors

**Solution**: Ensure the container app's managed identity has ACR pull permissions:
```bash
# This is automatically configured in our Bicep template
# but can be manually verified:
az role assignment list \
  --scope $(az acr show -n $ACR_NAME --query id -o tsv) \
  --query "[?roleDefinitionName=='AcrPull'].principalId" -o tsv
```

### Issue: Application not responding

**Solution**: Check logs for errors:
```bash
az containerapp logs show \
  --name aca-spring-app \
  --resource-group rg-aca-spring-app-dev \
  --tail 50
```

---

## Additional Resources

- [Azure Container Apps Documentation](https://learn.microsoft.com/azure/container-apps/)
- [Azure Container Registry Documentation](https://learn.microsoft.com/azure/container-registry/)
- [Azure Developer CLI Documentation](https://learn.microsoft.com/azure/developer/azure-developer-cli/)
- [Spring Boot Actuator Documentation](https://docs.spring.io/spring-boot/reference/actuator/index.html)

---

## Quick Command Reference

```bash
# Get application URL
az containerapp show --name aca-spring-app --resource-group rg-aca-spring-app-dev --query "properties.configuration.ingress.fqdn" -o tsv

# Test endpoint
curl https://$(az containerapp show --name aca-spring-app --resource-group rg-aca-spring-app-dev --query "properties.configuration.ingress.fqdn" -o tsv)/

# Stream logs
az containerapp logs show --name aca-spring-app --resource-group rg-aca-spring-app-dev --follow

# Rebuild and deploy
ACR_NAME=$(az acr list -g rg-aca-spring-app-dev --query "[0].name" -o tsv) && \
az acr build --registry $ACR_NAME --image aca-spring-app:latest . && \
az containerapp update --name aca-spring-app --resource-group rg-aca-spring-app-dev --image ${ACR_NAME}.azurecr.io/aca-spring-app:latest

# Delete everything
az group delete --name rg-aca-spring-app-dev --yes --no-wait
```
