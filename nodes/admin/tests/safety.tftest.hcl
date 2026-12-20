# Synthetic IDs only. Every provider is mocked; no Azure login/backend.
mock_provider "azurerm" {
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-4000-8000-000000000001/resourceGroups/rg-hd-admin-dev/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-hd-admin-dev"
      principal_id = "00000000-0000-4000-8000-000000000004"
    }
  }
}
variables {
  subscription_id    = "00000000-0000-4000-8000-000000000001"
  tenant_id          = "00000000-0000-4000-8000-000000000002"
  operator_object_id = "00000000-0000-4000-8000-000000000003"
}
run "one_private_console" {
  command = plan
  assert {
    condition     = azurerm_container_app.admin.template[0].min_replicas == 1 && azurerm_container_app.admin.template[0].max_replicas == 1 && azurerm_container_app.admin.revision_mode == "Single"
    error_message = "Sessions live in the process: exactly one replica may serve."
  }
  assert {
    condition     = !azurerm_container_app.admin.ingress[0].allow_insecure_connections && azurerm_container_app.admin.ingress[0].target_port == 8080
    error_message = "The console is served over HTTPS only."
  }
  assert {
    condition     = azurerm_container_app.admin.identity[0].type == "UserAssigned" && length(azurerm_container_app.admin.secret) == 0
    error_message = "The app signs in as itself and holds no secret of its own."
  }
}
run "least_access" {
  command = plan
  assert {
    condition     = { for key, grant in azurerm_role_assignment.app : key => grant.role_definition_name } == { registry = "AcrPull", vault = "Key Vault Secrets User" }
    error_message = "The app pulls its image and reads its own vault, nothing more."
  }
  assert {
    condition     = azurerm_role_assignment.operator.role_definition_name == "Key Vault Secrets Officer" && azurerm_role_assignment.operator.principal_id == var.operator_object_id
    error_message = "Only the operator may set the vault's secrets."
  }
}
run "reject_wrong_operator" {
  command = plan
  variables { operator_object_id = "someone" }
  expect_failures = [var.operator_object_id]
}
