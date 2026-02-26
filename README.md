# Azure & Cloudflare Environment Setup

This repository contains Terraform Code in which all Cloudflare configurations & Azure Resources/Directories are created with.

## Features & Code Details
  **Secure Network:** Creates a private virtual network (VNet) for the Cloudflared agent VM, which is not exposed to the public internet
  
  **Automated Cloudflared Agent VM:**
    Provisions a Linux VM to automatically run the Cloudflared agent
  
  **Network Security:** 
  
  - A **Network Security Group (NSG)** is created and attached to the VM's subnet to only permit essential outbound traffic for the         Cloudflare Tunnel on port **7844**

  **Resource Group:** A data block is used to reference an existing resource group, it will not create a new one

  **Configurable:** Uses variables to let you easily customize resource names, IP addresses, and VM specifications



