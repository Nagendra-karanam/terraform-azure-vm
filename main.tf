provider "azurerm" {
  features {}
  use_cli         = true
  subscription_id = var.subscription_id # Replace with your Azure subscription ID
  tenant_id       = var.tenant_id       # Replace with your Azure tenant ID

}
resource "azurerm_resource_group" "rg" {
  name     = var.rg_name
  location = var.location
}

resource "azurerm_virtual_network" "vnet" {
  name                = var.vnet_name
  address_space       = [var.vnet_cidr]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

}
resource "azurerm_subnet" "subnet" {
  name                 = var.subnet_name
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [var.subnet_cidr]
}

resource "azurerm_public_ip" "Public_ip" {
  name                = var.public_ip_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Standard" # Basic allows Dynamic
  allocation_method   = "Static"   # Static IP address

}

resource "azurerm_network_security_group" "nsg" {
  name                = var.nsg_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

}

resource "azurerm_network_interface" "nic" {
  name                = var.nic_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.Public_ip.id
  }
}
resource "azurerm_network_interface_security_group_association" "nic_nsg" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}


resource "azurerm_linux_virtual_machine" "vm_ssh" {
  count                           = var.admin_password == null ? 0 : 1
  name                            = var.vm_name
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = azurerm_resource_group.rg.location
  size                            = var.vm_size
  admin_username                  = var.admin_username
  network_interface_ids           = [azurerm_network_interface.nic.id, ]
  disable_password_authentication = true


  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    name                 = "${var.vm_name}-osdisk"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04_lts"
    version   = "latest"
  }
  admin_ssh_key {
    username   = var.vm_user
    public_key = file(var.ssh_public_key)
  }
  tags = var.tags
}
resource "azurerm_linux_virtual_machine" "vm_pwd" {
  count                           = var.admin_password != null ? 1 : 0
  name                            = var.vm_name
  resource_group_name             = azurerm_resource_group.rg.name
  location                        = azurerm_resource_group.rg.location
  size                            = var.vm_size
  admin_username                  = var.admin_username
  network_interface_ids           = [azurerm_network_interface.nic.id, ]
  disable_password_authentication = false

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    name                 = "${var.vm_name}-osdisk"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04_lts"
    version   = "latest"
  }
  tags = var.tags
}


#Handy locals to reference the active VM (WORKS FOR EITHER PATHS)
locals {
  # Pick the single VM regardless of whether vm_ssh or vm_pwd was created
  vm_ids   = concat(azurerm_linux_virtual_machine.vm_ssh[*].id, azurerm_linux_virtual_machine.vm_pwd[*].id)
  vm_names = concat(azurerm_linux_virtual_machine.vm_ssh[*].name, azurerm_linux_virtual_machine.vm_pwd[*].name)
  vm_private_ips = concat(
    azurerm_linux_virtual_machine.vm_ssh[*].private_ip_address,
    azurerm_linux_virtual_machine.vm_pwd[*].private_ip_address
  )

  vm_id         = one(local.vm_ids)
  vm_name       = one(local.vm_names)
  vm_private_ip = one(local.vm_private_ips)

  # Public IP comes from the Public IP resource
  vm_public_ip = azurerm_public_ip.Public_ip.ip_address
}
