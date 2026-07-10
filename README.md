# Azure Terraform Modular Web Infrastructure

## Project Overview

### Introduction

This repository contains a modular Terraform project for deploying a web infrastructure on Microsoft Azure. The infrastructure is organized using reusable Terraform modules, allowing each Azure resource to be managed independently while remaining part of a single deployment.

The project follows Infrastructure as Code (IaC) principles by separating networking, security, compute, and load balancing into dedicated modules. A parent module coordinates the deployment by passing configuration to child modules, managing resource dependencies, and connecting resources through module outputs.

The deployed environment consists of a virtual network with multiple subnets, Network Security Groups, Azure Bastion for secure administration, two Ubuntu Linux virtual machines running NGINX, and an Azure Standard Load Balancer that distributes HTTP traffic across the web servers.

The infrastructure is configuration-driven through variables, nested maps, and `for_each`, making it straightforward to add, modify, or remove resources without duplicating Terraform code.



### Project Objectives

* Build a modular Azure infrastructure using Terraform.
* Apply Infrastructure as Code (IaC) practices for repeatable deployments.
* Organize infrastructure using reusable parent and child modules.
* Provision Azure networking, security, compute, and load balancing resources.
* Configure two Ubuntu web servers behind an Azure Standard Load Balancer.
* Demonstrate dynamic resource creation using `for_each` and nested map variables.
* Manage resource relationships using module outputs and references.

### Key Highlights

| Area                   | Implementation                            |
| ---------------------- | ----------------------------------------- |
| Infrastructure as Code | Terraform                                 |
| Architecture           | Parent and Child Modules                  |
| Resource Creation      | Dynamic using `for_each`                  |
| Configuration          | Nested Map Variables                      |
| Networking             | Virtual Network with Multiple Subnets     |
| Security               | Network Security Groups and Azure Bastion |
| Compute                | Two Ubuntu Linux Virtual Machines         |
| Web Server             | NGINX                                     |
| Load Balancing         | Azure Standard Load Balancer              |
| Module Communication   | Module Outputs and Resource References    |



# Solution Architecture

## Architecture Overview

The infrastructure is deployed within a dedicated Azure Virtual Network and is organized into multiple layers to separate networking, security, administration, compute, and load balancing.

Administrative access is provided through Azure Bastion, allowing the Ubuntu virtual machines to remain on private networking without exposing SSH to the public internet.

The web tier consists of two Ubuntu Linux virtual machines running NGINX. Both virtual machines are registered with an Azure Standard Load Balancer backend pool. A health probe continuously monitors the availability of each web server, and the load balancer forwards incoming HTTP requests only to healthy backend instances.

Terraform modules are used to provision and connect Azure resources. Each child module is responsible for a specific Azure resource, while the parent module coordinates the deployment by passing configuration values, consuming module outputs, and maintaining resource relationships.

This modular design simplifies maintenance, improves code reuse, and makes the infrastructure easier to extend as additional resources or environments are introduced.

---

## Architecture Diagram

> **Architecture diagram will be added here.**

---

## Infrastructure Flow

```text
Internet
    │
    ▼
Public IP
    │
    ▼
Azure Standard Load Balancer
    │
    ▼
Backend Address Pool
    │
 ┌──┴───────────────┐
 ▼                  ▼
Ubuntu VM-1     Ubuntu VM-2
(NGINX)          (NGINX)
 │                  │
 └────────┬─────────┘
          │
          ▼
Virtual Network
    │
    ├── Web Subnet 1
    ├── Web Subnet 2
    └── AzureBastionSubnet
              │
              ▼
        Azure Bastion
              │
              ▼
      Secure Administrative Access
```

### Design Decisions

| Component                    | Purpose                                                    |
| ---------------------------- | ---------------------------------------------------------- |
| Virtual Network              | Provides a private network for all Azure resources.        |
| Multiple Subnets             | Separates infrastructure based on resource roles.          |
| Azure Bastion                | Enables secure administration without public SSH access.   |
| Network Security Groups      | Controls inbound and outbound network traffic.             |
| Ubuntu Virtual Machines      | Hosts the NGINX web application.                           |
| Azure Standard Load Balancer | Distributes incoming HTTP requests across backend servers. |
| Health Probe                 | Verifies backend availability before forwarding traffic.   |
| Terraform Modules            | Organizes infrastructure into reusable components.         |
| Module Outputs               | Shares resource information between modules.               |
| `for_each` & Nested Maps     | Enables scalable, configuration-driven deployments.        |



# Technology Stack

The project combines Terraform with Microsoft Azure services to provision, secure, and manage the infrastructure. Each technology has a specific role within the deployment.

| Technology                        | Purpose                                                                                        |
| --------------------------------- | ---------------------------------------------------------------------------------------------- |
| **Terraform**                     | Provisions and manages Azure infrastructure using Infrastructure as Code (IaC).                |
| **Microsoft Azure**               | Cloud platform hosting all infrastructure resources.                                           |
| **Azure Resource Manager (ARM)**  | Receives Terraform requests and creates Azure resources.                                       |
| **Virtual Network (VNet)**        | Provides private network connectivity between Azure resources.                                 |
| **Network Security Groups (NSG)** | Controls inbound and outbound network traffic.                                                 |
| **Azure Bastion**                 | Provides secure browser-based access to virtual machines without exposing SSH to the internet. |
| **Ubuntu Linux**                  | Operating system for the web servers.                                                          |
| **NGINX**                         | Serves HTTP requests from the virtual machines.                                                |
| **Azure Standard Load Balancer**  | Distributes incoming traffic across healthy backend virtual machines.                          |
| **Git & GitHub**                  | Version control and source code management.                                                    |
| **Visual Studio Code**            | Primary development environment for writing and managing Terraform code.                       |

## Infrastructure as Code Practices

The project follows several Terraform practices to keep the infrastructure organized and maintainable.

* Modular infrastructure using parent and child modules
* Configuration-driven deployments using variables
* Dynamic resource creation with `for_each`
* Nested map variables for scalable configuration
* Module outputs for resource sharing
* Resource references for dependency management
* Reusable module design to support future expansion



# Project Structure

The repository is organized to separate environment-specific configuration from reusable Terraform modules. This structure keeps the infrastructure easier to maintain, extend, and manage as the project grows.

```text
.
├── environment/
│   ├── dev/
│   │   ├── main.tf
│   │   ├── provider.tf
│   │   ├── variables.tf
│   │   ├── terraform.tfvars
│   │   └── versions.tf
│   │
│   ├── qa/
│   │   ├── main.tf
│   │   ├── provider.tf
│   │   ├── variables.tf
│   │   ├── terraform.tfvars
│   │   └── versions.tf
│   │
│   └── prod/
│       ├── main.tf
│       ├── provider.tf
│       ├── variables.tf
│       ├── terraform.tfvars
│       └── versions.tf
│
├── modules/
│   ├── resource_group/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── virtual_network/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── subnet/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── network_security_group/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── subnet_network_security_group_association/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── public_ip/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── bastion_host/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── network_interface/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── linux_virtual_machine/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── load_balancer/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── backend_address_pool/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── health_probe/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── load_balancer_rule/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   └── network_interface_backend_address_pool_association/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
├── architecture/
├── screenshots/
├── .gitignore
├── LICENSE
└── README.md
```

## Repository Organization

| Directory         | Purpose                                                                                     |
| ----------------- | ------------------------------------------------------------------------------------------- |
| **environment/**  | Stores the parent Terraform configuration and environment-specific values.                  |
| **modules/**      | Contains reusable child modules for individual Azure resources.                             |
| **architecture/** | Contains infrastructure and deployment architecture diagrams.                               |
| **screenshots/**  | Stores Azure Portal and deployment screenshots used in the documentation.                   |
| **README.md**     | Provides project documentation, architecture, deployment steps, and implementation details. |

## Module Design

The infrastructure is built using a parent-child module architecture.

* The **parent module** coordinates the deployment and passes configuration to child modules.
* Each **child module** is responsible for provisioning a single Azure resource or resource group.
* Module outputs are used to share resource information between modules.
* Resource references establish relationships between dependent resources.
* This approach reduces code duplication and simplifies future maintenance.



# Infrastructure Deployment

## Prerequisites

Before deploying the infrastructure, ensure the following requirements are available:

* Microsoft Azure subscription
* Terraform installed
* Azure CLI installed
* Git
* Visual Studio Code (recommended)
* An authenticated Azure CLI session

---

## Deployment Workflow

The infrastructure is deployed using the standard Terraform workflow.

```text
Write Configuration
        │
        ▼
terraform init
        │
        ▼
terraform validate
        │
        ▼
terraform plan
        │
        ▼
terraform apply
        │
        ▼
Azure Resource Manager
        │
        ▼
Azure Infrastructure
```

---

## Deployment Commands

```bash
# Initialize Terraform
terraform init

# Validate the configuration
terraform validate

# Review the execution plan
terraform plan

# Deploy the infrastructure
terraform apply

# View deployed resources
terraform state list

# Remove the infrastructure
terraform destroy
```

---

## Verification

After a successful deployment, verify the following:

* Resource Group is created.
* Virtual Network and subnets are available.
* Network Security Groups are associated correctly.
* Azure Bastion is deployed successfully.
* Both Ubuntu virtual machines are running.
* NGINX is accessible through the Load Balancer Public IP.
* Health Probe reports healthy backend instances.
* Terraform completes without errors.



# Infrastructure Components

The infrastructure is built using independent Terraform modules, where each module provisions a specific Azure resource. Together, these modules create a complete web infrastructure with networking, security, compute, and load balancing capabilities.

| Component                         | Purpose                                                                                         |
| --------------------------------- | ----------------------------------------------------------------------------------------------- |
| **Resource Group**                | Provides a logical container for managing all Azure resources.                                  |
| **Virtual Network**               | Establishes a private network for communication between Azure resources.                        |
| **Subnets**                       | Separate infrastructure into dedicated network segments for different workloads.                |
| **Network Security Groups**       | Control inbound and outbound network traffic using security rules.                              |
| **Public IP Addresses**           | Provide public connectivity for external-facing Azure services.                                 |
| **Azure Bastion**                 | Enables secure browser-based access to virtual machines without exposing SSH over the internet. |
| **Network Interfaces**            | Connect virtual machines to the Azure Virtual Network.                                          |
| **Ubuntu Linux Virtual Machines** | Host the NGINX web application.                                                                 |
| **Azure Standard Load Balancer**  | Distributes incoming HTTP requests across multiple backend virtual machines.                    |
| **Backend Address Pool**          | Groups backend virtual machines that receive load-balanced traffic.                             |
| **Health Probe**                  | Continuously checks backend server availability before routing traffic.                         |
| **Load Balancer Rule**            | Defines how frontend traffic is forwarded to backend servers.                                   |
| **Backend Pool Association**      | Registers each virtual machine with the Load Balancer backend pool.                             |

---

## Terraform Design

The infrastructure follows a modular deployment model.

* Each Azure resource is implemented as an independent Terraform module.
* A parent module coordinates the complete deployment.
* Child modules receive configuration through input variables.
* Module outputs are used to exchange resource information between modules.
* Resource references establish relationships across modules.
* `for_each` and nested map variables support scalable, configuration-driven deployments.
* Explicit dependencies are defined only where Terraform cannot infer resource order automatically.


# Learning Outcomes

This project provided practical experience in designing and deploying Azure infrastructure using Terraform while following Infrastructure as Code (IaC) practices.

## Terraform

* Organizing infrastructure using parent and child modules
* Building reusable Terraform modules
* Managing module inputs and outputs
* Using variables and nested map configurations
* Creating resources dynamically with `for_each`
* Establishing resource relationships through references
* Managing deployment dependencies
* Structuring Terraform projects for maintainability

## Microsoft Azure

* Azure Resource Group management
* Virtual Network and subnet design
* Network Security Group configuration
* Secure virtual machine administration using Azure Bastion
* Ubuntu Linux virtual machine provisioning
* Azure Standard Load Balancer configuration
* Backend pool and health probe implementation
* End-to-end infrastructure deployment using Azure Resource Manager

## Engineering Practices

* Infrastructure as Code (IaC)
* Modular infrastructure design
* Configuration-driven deployments
* Reusable infrastructure components
* Version-controlled infrastructure
* Production-style repository organization
* Infrastructure documentation


