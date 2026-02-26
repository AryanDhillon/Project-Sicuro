# This Terraform configuration provisions the complete Azure network,
# including all three Virtual Networks,
# VNet peering, a Network Security Group (NSG) with rules, and a virtual machine
# to host the Cloudflared agent.
# This version ensures the virtual machine is private and not exposed to the public internet.
# -----------------------------------------------------------------------------
# Configuration Variables
# -----------------------------------------------------------------------------

variable "resource_group_name" {
  description = "The name of the resource group for all resources."
  type        = string
  default     = "cloudflare-prod-centralcanada-rg"
}

# VNet for Cloudflared Agent
variable "vnet_external_access_name" {
  description = "The name of the VNet for external access."
  type        = string
  default     = "vnet-external-access"
}

variable "vnet_external_access_cidr" {
  description = "The address space for the external access VNet."
  type        = list(string)
  default     = ["10.100.0.0/27"]
}

variable "subnet_external_access_name" {
  description = "The name of the subnet for the Cloudflared agent."
  type        = string
  default     = "snet-external-access"
}

variable "subnet_external_access_cidr" {
  description = "The address prefix for the Cloudflared agent subnet."
  type        = list(string)
  default     = ["10.100.0.0/27"]
}

# # VNet for Grafana Demo
# variable "vnet_grafana_name" {
#   description = "The name of the VNet for the Grafana demo."
#   type        = string
#   default     = "Grafana-Demo-VNet2"
# }

# variable "vnet_grafana_cidr" {
#   description = "The address space for the Grafana VNet."
#   type        = list(string)
#   default     = ["10.1.0.0/16"]
# }

# # VNet for Backstage Demo
# variable "vnet_backstage_name" {
#   description = "The name of the VNet for the Backstage demo."
#   type        = string
#   default     = "Backstage-Demo-VNet3"
# }

# variable "vnet_backstage_cidr" {
#   description = "The address space for the Backstage VNet."
#   type        = list(string)
#   default     = ["10.2.0.0/16"]
# }

# VM Configuration
variable "vm_name" {
  description = "The name of the virtual machine."
  type        = string
  default     = "vm-external-access-001"
}

variable "vm_size" {
  description = "The size of the virtual machine."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_username" {
  description = "The username for the VM."
  type        = string
  default     = "tridentadmin"
}

# -----------------------------------------------------------------------------
# Azure Provider Configuration
# -----------------------------------------------------------------------------

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

# -----------------------------------------------------------------------------
# Resource Definitions
# -----------------------------------------------------------------------------

# Data source for the existing Azure Resource Group
# This tells Terraform to use a pre-existing resource group instead of creating a new one.
data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

# -----------------------------------------------------------------------------
# Networking: External Access VNet and Subnet
# -----------------------------------------------------------------------------

# Create the VNet for external access
resource "azurerm_virtual_network" "external_access" {
  name                = var.vnet_external_access_name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  address_space       = var.vnet_external_access_cidr
}

# Create the subnet for the Cloudflared agent
resource "azurerm_subnet" "external_access_subnet" {
  name                 = var.subnet_external_access_name
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.external_access.name
  address_prefixes     = var.subnet_external_access_cidr
}

# NSG for Cloudflare Agent Subnet
resource "azurerm_network_security_group" "cloudflared_nsg" {
  name                = "nsg-${var.vm_name}" # Dynamically set NSG name based on VM name variable
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name

  # NSG Rule to allow outbound traffic on port 7844 (preferred) for the Cloudflare Tunnel 
  security_rule {
    name                       = "Allow_Cloudflare_Outbound"
    priority                   = 110
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "7844"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }
}

# Associate the NSG with the subnet
resource "azurerm_subnet_network_security_group_association" "nsg_association" {
  subnet_id                 = azurerm_subnet.external_access_subnet.id
  network_security_group_id = azurerm_network_security_group.cloudflared_nsg.id
}

# -----------------------------------------------------------------------------
# Networking: Demo VNets
# -----------------------------------------------------------------------------

# Create the VNet for the Grafana demo
# resource "azurerm_virtual_network" "grafana_demo" {
#   name                = var.vnet_grafana_name
#   location            = data.azurerm_resource_group.main.location
#   resource_group_name = data.azurerm_resource_group.main.name
#   address_space       = var.vnet_grafana_cidr
# }

# # Create the VNet for the Backstage demo
# resource "azurerm_virtual_network" "backstage_demo" {
#   name                = var.vnet_backstage_name
#   location            = data.azurerm_resource_group.main.location
#   resource_group_name = data.azurerm_resource_group.main.name
#   address_space       = var.vnet_backstage_cidr
# }

# -----------------------------------------------------------------------------
# Networking: VNet Peering
# -----------------------------------------------------------------------------

# # Peer External Access VNet to Grafana Demo VNet
# resource "azurerm_virtual_network_peering" "external_to_grafana" {
#   name                      = "peering-external-to-grafana"
#   resource_group_name       = data.azurerm_resource_group.main.name
#   virtual_network_name      = azurerm_virtual_network.external_access.name
#   remote_virtual_network_id = azurerm_virtual_network.grafana_demo.id
# }

# resource "azurerm_virtual_network_peering" "grafana_to_external" {
#   name                      = "peering-grafana-to-external"
#   resource_group_name       = data.azurerm_resource_group.main.name
#   virtual_network_name      = azurerm_virtual_network.grafana_demo.name
#   remote_virtual_network_id = azurerm_virtual_network.external_access.id
# }

# # Peer External Access VNet to Backstage Demo VNet
# resource "azurerm_virtual_network_peering" "external_to_backstage" {
#   name                      = "peering-external-to-backstage"
#   resource_group_name       = data.azurerm_resource_group.main.name
#   virtual_network_name      = azurerm_virtual_network.external_access.name
#   remote_virtual_network_id = azurerm_virtual_network.backstage_demo.id
# }

# resource "azurerm_virtual_network_peering" "backstage_to_external" {
#   name                      = "peering-backstage-to-external"
#   resource_group_name       = data.azurerm_resource_group.main.name
#   virtual_network_name      = azurerm_virtual_network.backstage_demo.name
#   remote_virtual_network_id = azurerm_virtual_network.external_access.id
# }

# -----------------------------------------------------------------------------
# Compute: Virtual Machine for Cloudflared Agent
# -----------------------------------------------------------------------------

# Create a network interface for the VM
resource "azurerm_network_interface" "vm_nic" {
  name                = "${var.vm_name}-nic"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.external_access_subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

# Create the VM
resource "azurerm_linux_virtual_machine" "cloudflared_vm" {
  name                  = var.vm_name
  location              = data.azurerm_resource_group.main.location
  resource_group_name   = data.azurerm_resource_group.main.name
  size                  = var.vm_size
  admin_username        = var.admin_username
  disable_password_authentication = true

  network_interface_ids = [azurerm_network_interface.vm_nic.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  admin_ssh_key {
    username   = var.admin_username
    public_key = file("~/.ssh/id_rsa.pub") # Adjust to SSH public key path
  }
}

# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------

output "resource_group_name" {
  value = data.azurerm_resource_group.main.name
}

output "vm_private_ip" {
  value = azurerm_network_interface.vm_nic.private_ip_address
}
