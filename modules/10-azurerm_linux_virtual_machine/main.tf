data "azurerm_key_vault" "kv_web" {
  name                = var.key_vault_name
  resource_group_name = var.key_vault_rg
}

data "azurerm_key_vault_secret" "username" {
  name         = "vm-admin-username"
  key_vault_id = data.azurerm_key_vault.kv_web.id
}

data "azurerm_key_vault_secret" "password" {
  name         = "vm-admin-password"
  key_vault_id = data.azurerm_key_vault.kv_web.id
}


resource "azurerm_linux_virtual_machine" "LinxVM" {
  for_each = var.linxvm
  name                = each.value.name
  resource_group_name = each.value.resource_group_name
  location            = each.value.location
  size                = each.value.size
  admin_username      = data.azurerm_key_vault_secret.username.value
  admin_password        = data.azurerm_key_vault_secret.password.value
  disable_password_authentication = false
  network_interface_ids = [var.nic_ID[each.value.network_interface_ids]]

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