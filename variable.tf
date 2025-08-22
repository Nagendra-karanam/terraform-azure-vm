variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}
variable "tenant_id" {
  description = "Azure Tenant ID"
  type        = string
}
variable "rg_name" {}
variable "location" { default = "East US" }
variable "vnet_name" {}
variable "vnet_cidr" {}
variable "subnet_name" {}
variable "subnet_cidr" {}
variable "vm_size" {
  description = "Azure VM size"
  type        = string
  default     = "Standard_B1s"
}
variable "vm_name" {}
variable "vm_user" {}
variable "ssh_public_key" {
  description = "Path to the SSH public key file"
  type        = string
  default     = "~/.ssh/id_rsa.pub" # Adjust this to your real path
}
variable "admin_username" {
  description = "Username for the VM admin"
  type        = string
  default     = "azureuser"
}
variable "admin_password" {
  description = "optional password for the VM admin, leave unset for SSH key auth"
  type        = string
  default     = null
  sensitive   = true
}
variable "tags" {
  description = "Tags to apply to the resources"
  type        = map(string)
  default = {
    Environment = "Development"
    Project     = "Terraform Azure VM"
    cost_center = "demo"
  }
}
variable "nic_name" {
  description = "Name of the Network Interface"
  type        = string
}

variable "nsg_name" {
  description = "Name of the Network Security Group"
  type        = string
}

variable "public_ip_name" {
  description = "Name of the Public IP"
  type        = string
}
