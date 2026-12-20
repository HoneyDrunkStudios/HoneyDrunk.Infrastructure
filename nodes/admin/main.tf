# The private operations console: one resource group, its vault and one app that
# is reachable over HTTPS and answers nobody before workforce sign-in.
locals {
  location = "eastus2"
  platform = "/subscriptions/${var.subscription_id}/resourceGroups/rg-hd-platform-dev/providers"
  registry = "${local.platform}/Microsoft.ContainerRegistry/registries/acrhdshareddev"
  tags = {
    "hd:node"        = "honeydrunk-admin"
    "hd:env"         = "dev"
    "hd:owner"       = "honeydrunkstudios"
    "hd:cost-center" = "admin"
    "hd:dr-tier"     = "T2"
    "hd:adr"         = "ADR-0077"
  }
}

resource "azurerm_resource_group" "admin" {
  name     = "rg-hd-admin-dev"
  location = local.location
  tags     = local.tags
  lifecycle { prevent_destroy = true }
}

module "vault" {
  source              = "../../modules/secrets/key-vault"
  name                = "kv-hd-admin-dev"
  resource_group_name = azurerm_resource_group.admin.name
  location            = local.location
  tags                = local.tags
  tenant_id           = var.tenant_id
}

module "diagnostics" {
  source             = "../../modules/observability/diagnostics"
  target_resource_id = module.vault.id
  workspace_id       = "${local.platform}/Microsoft.OperationalInsights/workspaces/log-hd-shared-dev"
  log_categories     = ["AuditEvent"]
}

# User-assigned, not the usual system-assigned: the workforce app registration
# trusts it in place of a client secret, and Entra accepts only this kind there.
resource "azurerm_user_assigned_identity" "admin" {
  name                = "id-hd-admin-dev"
  resource_group_name = azurerm_resource_group.admin.name
  location            = local.location
  tags                = local.tags
  lifecycle { prevent_destroy = true }
}

# The app starts on a public sample that listens on the same port. Releases own
# the image, the settings and the revision name from then on.
resource "azurerm_container_app" "admin" {
  name                         = "ca-hd-admin-dev"
  resource_group_name          = azurerm_resource_group.admin.name
  container_app_environment_id = "${local.platform}/Microsoft.App/managedEnvironments/cae-hd-dev"
  # One replica serves, so there is no second revision to split traffic with.
  revision_mode = "Single"
  tags          = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.admin.id]
  }

  registry {
    server   = "acrhdshareddev.azurecr.io"
    identity = azurerm_user_assigned_identity.admin.id
  }

  ingress {
    external_enabled           = true
    allow_insecure_connections = false
    target_port                = 8080
    transport                  = "auto"
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    # Sessions live in the process, so never more than one; never none, or each visit signs in again.
    min_replicas = 1
    max_replicas = 1
    container {
      name   = "admin"
      image  = "mcr.microsoft.com/dotnet/samples:aspnetapp"
      cpu    = 0.25
      memory = "0.5Gi"
    }
  }

  # The pull role must exist before a release's first revision does.
  depends_on = [azurerm_role_assignment.app]

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [template[0].container[0].image, template[0].container[0].env, template[0].revision_suffix]
  }
}

resource "azurerm_role_assignment" "app" {
  for_each = {
    registry = { scope = local.registry, role = "AcrPull" }
    vault    = { scope = module.vault.id, role = "Key Vault Secrets User" }
  }
  scope                = each.value.scope
  role_definition_name = each.value.role
  principal_id         = azurerm_user_assigned_identity.admin.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "operator" {
  scope                = module.vault.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = var.operator_object_id
  principal_type       = "User"
}
