# Azure Terraform Modular Web Infrastructure

## Project Overview

### Introduction

This repository contains an enterprise-grade, modular Terraform project for deploying a highly available, secure web infrastructure on Microsoft Azure. The architecture is organized using 15 reusable child modules, allowing each Azure resource type to be managed independently while remaining part of a cohesive multi-environment deployment (`dev`, `qa`, `prod`).

The project follows Infrastructure as Code (IaC) best practices by separating networking, security, compute, credentials management, and load balancing into dedicated modules. A parent environment module coordinates the deployment by passing configuration maps to child modules, managing resource dependencies, and establishing dynamic resource linkages through module outputs.

The deployed environment consists of a Virtual Network with multiple subnets, Network Security Groups, Azure Bastion for secure private VM management, two Ubuntu Linux Virtual Machines running NGINX web servers, and an Azure Standard Load Balancer that dynamically distributes HTTP traffic across backend instances.

The infrastructure is configuration-driven through HCL maps and `for_each` meta-arguments, making it easy to scale, modify, or extend resources across different environments without code duplication.

---

### Project Objectives

* **Modular Architecture**: Structure Azure infrastructure using 15 independent parent-child Terraform modules.
* **Infrastructure as Code (IaC)**: Achieve repeatable, environment-agnostic deployments for Dev, QA, and Production.
* **Automated Web Server Provisioning**: Execute Cloud-Init custom data scripts (`install-nginx.yaml`) upon VM initialization to install Nginx and render a custom landing page.
* **Secure Credential Management**: Integration with Azure Key Vault (`kv-web-security`) to retrieve VM admin credentials dynamically at runtime.
* **High Availability & Load Balancing**: Deploy an Azure Standard Load Balancer with HTTP health probes to balance traffic across Ubuntu Linux web servers.
* **Zero Direct Public SSH Exposure**: Provide secure browser-based administrative access to VMs using Azure Bastion.
* **Dynamic Scale**: Use `for_each` and nested map variables (`terraform.tfvars`) for flexible resource creation.
* **Automated CI/CD**: Integrated GitLab CI/CD pipeline featuring automated validation, TFLint security scanning, Checkov compliance auditing, planning, and manual deployment.

---

### Key Highlights

| Area | Implementation |
| :--- | :--- |
| **Infrastructure as Code** | Terraform `~> 1.15` with AzureRM Provider `~> 4.80.0` |
| **Modular Design** | 15 Numerically Sequence Child Modules (`01` to `15`) |
| **State Management** | Remote State stored in Azure Blob Storage (`nova-backend` / `novatfstatefiles`) |
| **Authentication** | Azure Service Principal (`ARM_*` Environment Variables) |
| **Resource Creation** | Dynamic resource provisioning using `for_each` map variables |
| **Secrets Management** | Azure Key Vault data sources (`vm-admin-username`, `vm-admin-password`) |
| **Networking** | Azure VNet (`10.77.0.0/20`) with dedicated subnets for Bastion and Web tiers |
| **Security** | Network Security Group rules (Port 80/22) & Subnet-NSG Associations |
| **Administration** | Secure browser-based SSH access via Azure Bastion |
| **Compute & Provisioning** | Ubuntu 22.04 LTS Gen2 VMs with Cloud-Init (`install-nginx.yaml`) |
| **Load Balancing** | Azure Standard Load Balancer, Backend Address Pool, and Health Probes |
| **CI/CD Automation** | GitLab CI pipeline (`validate` -> `tflint`/`checkov` -> `plan` -> `deploy`) |

---

# Solution Architecture

## Architecture Overview

The infrastructure is deployed within a dedicated Azure Virtual Network (`vnet-web`) and is segmented into distinct subnets for administrative isolation and web tier distribution.

1. **Security & Secrets**: Admin credentials for Virtual Machines are stored securely in Azure Key Vault (`kv-web-security` in RG `rg-security`) and retrieved dynamically during execution.
2. **Administration Tier**: Azure Bastion (`bas-web`) is provisioned inside `AzureBastionSubnet` with its own dedicated static Public IP (`pip-bastion`). VMs do not require public IP addresses or internet-exposed SSH ports for administration.
3. **Compute Tier**: Two Ubuntu Linux Virtual Machines (`web1vm` and `web2vm`) are provisioned across separate subnets (`snet-web01` and `snet-web02`). During initial boot, Cloud-Init executes `install-nginx.yaml` to update system packages, install Nginx, generate a custom HTML landing page, and enable the service.
4. **Load Balancing Tier**: An Azure Standard Load Balancer (`LinxLoadBalancer`) is frontend-configured with a static Public IP (`pip-lb`). Incoming HTTP traffic on port 80 is forwarded to the backend pool (`LinxBackendPool`). An HTTP Health Probe continuously checks `/` on port 80 every 5 seconds to ensure traffic is routed only to healthy virtual machines.

---

## Infrastructure Architecture Diagram

```text
                           ┌─────────────────────────┐
                           │   Internet / Web Users  │
                           └────────────┬────────────┘
                                        │
                                        ▼
                           ┌─────────────────────────┐
                           │   Public IP: pip-lb     │
                           └────────────┬────────────┘
                                        │
                                        ▼
                  ┌───────────────────────────────────────────┐
                  │ Azure Standard Load Balancer              │
                  │ (LinxLoadBalancer)                        │
                  ├───────────────────────────────────────────┤
                  │ Health Probe: HTTP Port 80 (5s Interval)  │
                  └─────────────────────┬─────────────────────┘
                                        │
                                        ▼
                  ┌───────────────────────────────────────────┐
                  │ Backend Address Pool: LinxBackendPool     │
                  └──────────────┬─────────────┬──────────────┘
                                 │             │
                 ┌───────────────┘             └───────────────┐
                 ▼                                             ▼
  ┌──────────────────────────────┐              ┌──────────────────────────────┐
  │     Subnet: snet-web01       │              │     Subnet: snet-web02       │
  │       (10.77.1.0/24)         │              │       (10.77.2.0/24)         │
  ├──────────────────────────────┤              ├──────────────────────────────┤
  │ VM 1: web1vm (nic-web01)     │              │ VM 2: web2vm (nic-web02)     │
  │ Ubuntu 22.04 + Nginx         │              │ Ubuntu 22.04 + Nginx         │
  │ Cloud-Init: install-nginx    │              │ Cloud-Init: install-nginx    │
  └──────────────▲───────────────┘              └──────────────▲───────────────┘
                 │                                             │
                 └──────────────────────┬──────────────────────┘
                                        │
                                        │ (Traffic Filtered by nsg-web)
                                        │
                         ┌──────────────┴──────────────┐
                         │   Azure Bastion Subnet      │
                         │      (10.77.0.0/24)         │
                         ├─────────────────────────────┤
                         │ Bastion Host: bas-web       │
                         │ Public IP: pip-bastion      │
                         │ (Secure Browser SSH Access) │
                         └─────────────────────────────┘
```

---

## Infrastructure Design Decisions

| Component | Design Decision | Rationale |
| :--- | :--- | :--- |
| **Remote Backend** | Azure Blob Storage (`azurerm`) | Provides state locking, centralized state tracking, and team collaboration. |
| **Secrets Management** | Azure Key Vault Data Sources | Eliminates plaintext credentials in `.tfvars` or state code. |
| **Dynamic Provisioning** | Cloud-Init (`custom_data`) | Automates web server deployment (`nginx`) cleanly at launch without manual post-configuration. |
| **Bastion Host** | Azure Bastion | Provides zero-trust, browser-based SSH access without exposing VM SSH ports to the public internet. |
| **Subnet Isolation** | Multi-Subnet VNet Architecture | Segregates workload components into dedicated CIDR blocks (`10.77.0.0/24`, `10.77.1.0/24`, `10.77.2.0/24`). |
| **Load Balancing** | Standard SKU Load Balancer | Supports backend pool associations via NICs and provides robust health probing. |
| **Module Organization** | Sequenced Child Modules (`01`–`15`) | Establishes a modular lifecycle and clear dependency hierarchy. |

---

# Prerequisites & Setup Requirements

Before deploying the Terraform modules, the following pre-configurations **must** be completed on Microsoft Azure and your local development workspace.

---

## 1. Azure Service Principal Setup

The Terraform deployment requires an Azure Service Principal with `Contributor` privileges on the target Azure subscription.

### Create Service Principal via Azure CLI

Run the following command in Azure CLI to create a Service Principal:

```bash
az ad sp create-for-rbac \
  --name "sp-terraform-web-infra" \
  --role "Contributor" \
  --scopes "/subscriptions/<YOUR_AZURE_SUBSCRIPTION_ID>"
```

### Export Environment Variables

Set the generated credentials as environment variables for Terraform authentication:

```bash
# Linux / macOS / Bash
export ARM_CLIENT_ID="<appId>"
export ARM_CLIENT_SECRET="<password>"
export ARM_TENANT_ID="<tenant>"
export ARM_SUBSCRIPTION_ID="<subscription_id>"

# Windows PowerShell
$env:ARM_CLIENT_ID="<appId>"
$env:ARM_CLIENT_SECRET="<password>"
$env:ARM_TENANT_ID="<tenant>"
$env:ARM_SUBSCRIPTION_ID="<subscription_id>"
```

---

## 2. Pre-configured Azure Remote Backend

The parent environment (`environment/dev/provider.tf`) uses a remote Azure Blob Storage backend for Terraform state management. **This backend infrastructure must be created on Azure prior to running `terraform init`.**

### Required Backend Configuration (`provider.tf`)

```hcl
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "4.80.0"
    }
  }
  backend "azurerm" {
    resource_group_name  = "nova-backend"
    storage_account_name = "novatfstatefiles"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
  }
}
```

### CLI Script to Provision Backend (One-time Setup)

If the storage account does not already exist on Azure, execute the following Azure CLI commands:

```bash
# Create Resource Group for State Storage
az group create \
  --name nova-backend \
  --location centralindia

# Create Storage Account
az storage account create \
  --name novatfstatefiles \
  --resource-group nova-backend \
  --location centralindia \
  --sku Standard_LRS \
  --encryption-services blob

# Create Blob Container for Terraform State File
az storage container create \
  --name tfstate \
  --account-name novatfstatefiles
```

---

## 3. Pre-configured Azure Key Vault & Secrets

The VM provisioning module (`modules/10-azurerm_linux_virtual_machine/main.tf`) queries an existing Azure Key Vault to retrieve administrator login credentials securely:

```hcl
data "azurerm_key_vault" "kv_web" {
  name                = var.key_vault_name # e.g., "kv-web-security"
  resource_group_name = var.key_vault_rg   # e.g., "rg-security"
}

data "azurerm_key_vault_secret" "username" {
  name         = "vm-admin-username"
  key_vault_id = data.azurerm_key_vault.kv_web.id
}

data "azurerm_key_vault_secret" "password" {
  name         = "vm-admin-password"
  key_vault_id = data.azurerm_key_vault.kv_web.id
}
```

### CLI Script to Provision Key Vault & Secrets

Run the following commands to set up the Key Vault and populate the secrets prior to deployment:

```bash
# Create Resource Group for Key Vault
az group create --name rg-security --location centralindia

# Create Key Vault
az keyvault create \
  --name kv-web-security \
  --resource-group rg-security \
  --location centralindia

# Set Admin Username Secret
az keyvault secret set \
  --vault-name kv-web-security \
  --name vm-admin-username \
  --value "azureuser"

# Set Admin Password Secret
az keyvault secret set \
  --vault-name kv-web-security \
  --name vm-admin-password \
  --value "ComplexP@ssw0rd1234!"
```

---

# Cloud-Init Custom Data Script (`install-nginx.yaml`)

The compute module (`10-azurerm_linux_virtual_machine`) utilizes a custom Cloud-Init YAML script (`install-nginx.yaml`) to automate the installation and configuration of the web server on VM startup.

---

## Cloud-Init Integration in HCL

In `modules/10-azurerm_linux_virtual_machine/main.tf`, the script is base64-encoded and passed directly to `custom_data`:

```hcl
resource "azurerm_linux_virtual_machine" "LinxVM" {
  for_each                        = var.linxvm
  name                            = each.value.name
  resource_group_name             = each.value.resource_group_name
  location                        = each.value.location
  size                            = each.value.size
  admin_username                  = data.azurerm_key_vault_secret.username.value
  admin_password                  = data.azurerm_key_vault_secret.password.value
  disable_password_authentication = false
  network_interface_ids           = [var.nic_ID[each.value.network_interface_ids]]

  custom_data = base64encode(
    file("${path.module}/install-nginx.yaml")
  )

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
}
```

---

## Script Breakdown (`install-nginx.yaml`)

The Cloud-Init configuration executes three key operations:

```yaml
#cloud-config

# 1. Update package repositories
package_update: true

# 2. Install required packages
packages:
  - nginx

# 3. Create custom HTML landing page
write_files:
  - path: /var/www/html/index.html
    permissions: '0644'
    content: |
      <!DOCTYPE html>
      <html lang="en">
      <head>
        <meta charset="UTF-8">
        <title>Azure Terraform Web Infrastructure</title>
        ...
      </head>
      <body>
        ...
        <h1>Azure Terraform Web Infrastructure</h1>
        <p>Automated Infrastructure Provisioned using Terraform • Hosted on Microsoft Azure</p>
        <p><strong>Created by Chaitanya</strong></p>
        ...
      </body>
      </html>

# 4. Enable and restart Nginx service
runcmd:
  - systemctl enable nginx
  - systemctl restart nginx
```

### Key Functions of `install-nginx.yaml`:
1. **Package Management**: Triggers `apt update` and installs `nginx`.
2. **Dynamic UI Rendering**: Injects a styled dashboard into `/var/www/html/index.html` displaying:
   * **Deployment Status**: Confirmation of active Nginx service.
   * **Network Architecture**: Details for VNet (`vnet-web`), Subnets (`snet-web01`, `snet-web02`, `AzureBastionSubnet`), NSG (`nsg-web`), and Public IPs.
   * **Compute Resources**: Specifications for `web1vm` and `web2vm` (`Standard_D2s_v3`).
   * **Load Balancer Details**: Load Balancer SKU (`Standard`), Backend Pool (`LinxBackendPool`), and Health Probe parameters (HTTP Port 80, 5s interval).
3. **Service Management**: Enables `nginx` systemctl daemon and restarts the service automatically.

---

# Repository Directory Structure

```text
azure-terraform-modular-web-infrastructure/
├── .gitignore
├── .gitlab-ci.yml
├── LICENSE
├── README.md
├── environment/
│   ├── dev/
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   ├── provider.tf
│   │   ├── terraform.tfvars
│   │   └── variables.tf
│   ├── qa/
│   │   ├── main.tf
│   │   ├── outputs.tf
│   │   ├── provider.tf
│   │   ├── terraform.tfvars
│   │   └── variables.tf
│   └── prod/
│       ├── main.tf
│       ├── outputs.tf
│       ├── provider.tf
│       ├── terraform.tfvars
│       └── variables.tf
└── modules/
    ├── 01-azurerm_resource_group/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 02-azurerm_virtual_network/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 03-azurerm_subnet/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 04-azurerm_network_security_group/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 05-azurerm_network_security_rule/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 06-azurerm_subnet_network_security_group_association/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 07-azurerm_public_ip/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 08-azurerm_bastion_host/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 09-azurerm_network_interface/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 10-azurerm_linux_virtual_machine/
    │   ├── install-nginx.yaml
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 11-azurerm_lb/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 12-azurerm_lb_backend_address_pool/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 13-azurerm_lb_probe/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    ├── 14-azurerm_lb_rule/
    │   ├── main.tf
    │   ├── outputs.tf
    │   └── variables.tf
    └── 15-azurerm_network_interface_backend_address_pool_association/
        ├── main.tf
        ├── outputs.tf
        └── variables.tf
```

---

# Detailed Terraform Modules Reference

The architecture consists of 15 modular components. Each module isolates a specific Azure resource and exposes output maps consumed by downstream modules.

| # | Module Directory | Azure Resource | Key Inputs / Dependencies | Key Outputs |
| :--- | :--- | :--- | :--- | :--- |
| **01** | `01-azurerm_resource_group` | `azurerm_resource_group` | `var.rg` (Resource Group map) | `resource_group_name` |
| **02** | `02-azurerm_virtual_network` | `azurerm_virtual_network` | Depends on RG; `var.vn` | `virtual_network_name`, `virtual_network_id` |
| **03** | `03-azurerm_subnet` | `azurerm_subnet` | Depends on VNet; `var.sbn` | `subnet_id` (Map of Subnet IDs) |
| **04** | `04-azurerm_network_security_group` | `azurerm_network_security_group` | Depends on RG; `var.nsg` | `network_security_group_ID` |
| **05** | `05-azurerm_network_security_rule` | `azurerm_network_security_rule` | Depends on NSG; `var.nsr` | `network_security_rule_id` |
| **06** | `06-azurerm_subnet_network_security_group_association` | `azurerm_subnet_network_security_group_association` | `subnet_id`, `nsg_id` | Association ID |
| **07** | `07-azurerm_public_ip` | `azurerm_public_ip` | Depends on RG; `var.pip` | `public_ip_ID` (Map of PIP IDs) |
| **08** | `08-azurerm_bastion_host` | `azurerm_bastion_host` | Depends on `AzureBastionSubnet` & Bastion PIP | Bastion Host ID |
| **09** | `09-azurerm_network_interface` | `azurerm_network_interface` | Depends on Subnets; `var.nic` | `network_interface_ID` |
| **10** | `10-azurerm_linux_virtual_machine` | `azurerm_linux_virtual_machine` | Key Vault data, NIC IDs, `install-nginx.yaml` | Virtual Machine IDs |
| **11** | `11-azurerm_lb` | `azurerm_lb` | Depends on Load Balancer PIP; `var.lb` | `load_balancer_id` |
| **12** | `12-azurerm_lb_backend_address_pool` | `azurerm_lb_backend_address_pool` | Depends on LB ID; `var.bpool` | `lb_backend_pool_id` |
| **13** | `13-azurerm_lb_probe` | `azurerm_lb_probe` | Depends on LB ID; `var.lbprobe` | `lb_health_probe_id` |
| **14** | `14-azurerm_lb_rule` | `azurerm_lb_rule` | Depends on LB ID, Probe ID, Backend Pool ID | LB Rule ID |
| **15** | `15-azurerm_network_interface_backend_address_pool_association` | `azurerm_network_interface_backend_address_pool_association` | Maps NIC IP configs to LB Backend Pool | Association IDs |

---

# GitLab CI/CD Pipeline Integration

The repository includes a production-ready `.gitlab-ci.yml` pipeline that automates linting, security scanning, planning, and deployment.

---

## Pipeline Architecture & Stages

```text
┌─────────────────────────────────────────────────────────────┐
│                      GitLab CI/CD Pipeline                  │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ Stage 1: Validate                                           │
│  • Job: terraform_validate                                  │
│  • Command: terraform init & terraform validate             │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ Stage 2: Security Scans (Parallel Jobs)                     │
│  • Job: tflint_scan  -> Generates tflint_report.json        │
│  • Job: checkov_scan -> Generates checkov_report.json       │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ Stage 3: Plan                                               │
│  • Job: terraform_plan                                      │
│  • Command: terraform plan -out=tfplan.binary               │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│ Stage 4: Deploy (Manual Approval Required)                  │
│  • Job: terraform_apply                                     │
│  • Command: terraform apply tfplan.binary                    │
└─────────────────────────────────────────────────────────────┘
```

---

## Pipeline Configuration (`.gitlab-ci.yml`)

```yaml
image:
  name: hashicorp/terraform:1.15.6
  entrypoint: [""]

stages:
  - validate
  - security
  - plan
  - deploy

variables:
  TF_ROOT: "environment/dev"
  TF_IN_AUTOMATION: "true"

# 1. Validation Stage
terraform_validate:
  stage: validate
  before_script:
    - cd $TF_ROOT
  script:
    - terraform init -input=false
    - terraform validate

# 2. Security Stage - TFLint
tflint_scan:
  stage: security
  image:
    name: ghcr.io/terraform-linters/tflint:v0.64.0
    entrypoint: [""]
  script:
    - tflint --init
    - tflint --recursive --format json > tflint_report.json
  allow_failure: true
  artifacts:
    when: always
    paths:
      - tflint_report.json

# 3. Security Stage - Checkov Static Analysis
checkov_scan:
  stage: security
  image:
    name: bridgecrew/checkov:3.3.8
    entrypoint: [""]
  script:
    - checkov -d . --output json > checkov_report.json || true
  allow_failure: true
  artifacts:
    when: always
    paths:
      - checkov_report.json

# 4. Plan Stage
terraform_plan:
  stage: plan
  before_script:
    - cd $TF_ROOT
  script:
    - terraform init -input=false
    - terraform plan -input=false -out=tfplan.binary
  artifacts:
    when: always
    paths:
      - $TF_ROOT/tfplan.binary

# 5. Deploy Stage (Manual Approval Required)
terraform_apply:
  stage: deploy
  dependencies:
    - terraform_plan
  before_script:
    - cd $TF_ROOT
  script:
    - terraform init -input=false
    - terraform apply -input=false -auto-approve tfplan.binary
  when: manual
```

---

# Infrastructure Deployment Guide

Follow these steps to deploy the infrastructure manually from your workstation.

---

## Deployment Steps

### Step 1: Navigate to the Target Environment
Choose the appropriate environment folder (`dev`, `qa`, or `prod`):

```bash
cd environment/dev
```

### Step 2: Initialize Terraform
Initialize working directory, download AzureRM provider plugins, and connect to remote state storage:

```bash
terraform init
```

### Step 3: Validate Configuration Syntax
Validate HCL code formatting and dependency references:

```bash
terraform validate
```

### Step 4: Generate & Review Execution Plan
Review the proposed Azure resource additions:

```bash
terraform plan
```

### Step 5: Provision Infrastructure
Apply the configuration to provision Azure resources:

```bash
terraform apply
```
*(Enter `yes` when prompted to confirm execution)*

---

## Verification & Testing

After `terraform apply` completes successfully, verify the deployment:

### 1. Retrieve Public IP Addresses
Fetch output or inspect state to find the Load Balancer Public IP:

```bash
terraform output
# Or query Azure CLI
az network public-ip show \
  --resource-group rg-web \
  --name pip-lb \
  --query "ipAddress" \
  --output tsv
```

### 2. Test HTTP Access via Load Balancer
Send HTTP requests to the Load Balancer IP address to verify web server response:

```bash
curl -i http://<LOAD_BALANCER_PUBLIC_IP>
```
You should receive an HTTP `200 OK` response returning the custom HTML page generated by `install-nginx.yaml`.

### 3. Verify Health Probe Status
Check Azure Load Balancer backend health status using Azure CLI:

```bash
az network lb probe show-healthy-status \
  --resource-group rg-web \
  --lb-name LinxLoadBalancer
```

### 4. Administer Virtual Machines via Azure Bastion
To connect to `web1vm` or `web2vm` securely:
1. Open the **Azure Portal**.
2. Navigate to **Virtual Machines** -> `web1vm`.
3. Select **Connect** -> **Connect via Bastion**.
4. Enter the administrator username (`vm-admin-username`) and password (`vm-admin-password`) configured in Azure Key Vault (`kv-web-security`).

---

## Teardown / Cleanup

To destroy all provisioned infrastructure and avoid incurring Azure costs:

```bash
cd environment/dev
terraform destroy
```
*(Enter `yes` when prompted to confirm resource deletion)*

---

# Learning Outcomes & Engineering Value

This repository demonstrates modern cloud engineering principles:

* **Modular IaC Design**: Clean separation of concerns using 15 child modules.
* **Zero-Trust Security**: Private VM management via Azure Bastion and secrets protection with Azure Key Vault.
* **Automated Configuration Management**: Embedded Cloud-Init scripts for zero-touch Nginx provisioning.
* **Enterprise State Safety**: Remote state storage with locking via Azure Blob Storage.
* **Automated Quality Control**: Continuous integration pipeline with automated linting (`TFLint`) and security checks (`Checkov`).
