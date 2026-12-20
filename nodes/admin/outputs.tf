output "address" {
  description = "Where the console is served."
  value       = "https://${azurerm_container_app.admin.ingress[0].fqdn}"
}

output "client_id" {
  description = "The app's identity, as its settings name it."
  value       = azurerm_user_assigned_identity.admin.client_id
}

output "principal_id" {
  description = "The app's identity, as the workforce app registration trusts it."
  value       = azurerm_user_assigned_identity.admin.principal_id
}
