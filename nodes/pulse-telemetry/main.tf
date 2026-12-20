locals {
  location       = "eastus2"
  resource_group = "rg-hd-pulse-dev"
  scope          = "/subscriptions/82073da5-bd6d-4874-947e-73b791054cbc"
  workspace_id   = "${local.scope}/resourceGroups/rg-hd-platform-dev/providers/Microsoft.OperationalInsights/workspaces/log-hd-shared-dev"
  tags = {
    "hd:adr"         = "ADR-0040"
    "hd:cost-center" = "observability"
    "hd:dr-tier"     = "T2"
    "hd:env"         = "dev"
    "hd:node"        = "honeydrunk-pulse"
    "hd:owner"       = "honeydrunkstudios"
  }
  trace_streams = ["Microsoft-OTel-Traces-Spans", "Microsoft-OTel-Traces-Events", "Microsoft-OTel-Traces-Resources"]
  log_streams   = ["Microsoft-OTel-Logs"]
}

# Only the identity is read: the AzureRM data source would also copy the app's secrets into state.
data "azapi_resource" "collector" {
  type                   = "Microsoft.App/containerApps@2025-01-01"
  resource_id            = "${local.scope}/resourceGroups/${local.resource_group}/providers/Microsoft.App/containerApps/ca-hd-pulse-dev"
  response_export_values = ["identity.principalId"]
}

# Reads the OpenTelemetry tables. Nothing sends to it with its own key.
resource "azurerm_application_insights" "pulse" {
  name                         = "appi-hd-pulse-dev"
  resource_group_name          = local.resource_group
  location                     = local.location
  workspace_id                 = local.workspace_id
  application_type             = "web"
  retention_in_days            = 90
  sampling_percentage          = 100
  local_authentication_enabled = false
  tags                         = local.tags
  lifecycle { prevent_destroy = true }
}

resource "azapi_resource" "endpoint" {
  type      = "Microsoft.Insights/dataCollectionEndpoints@2024-03-11"
  name      = "dce-hd-pulse-dev"
  parent_id = "${local.scope}/resourceGroups/${local.resource_group}"
  location  = local.location
  tags      = local.tags
  body = {
    properties = {
      description = "Takes OTLP from the Pulse collector"
      networkAcls = { publicNetworkAccess = "Enabled" }
    }
  }
  response_export_values = ["properties.logsIngestion.endpoint"]
  lifecycle { prevent_destroy = true }
}

# Microsoft's OTLP rule for a sender that posts directly, without its metrics half.
resource "azapi_resource" "rule" {
  type      = "Microsoft.Insights/dataCollectionRules@2024-03-11"
  name      = "dcr-hd-pulse-dev"
  parent_id = "${local.scope}/resourceGroups/${local.resource_group}"
  location  = local.location
  tags      = local.tags
  body = {
    properties = {
      description              = "Stores the Pulse collector's OTLP traces and logs"
      dataCollectionEndpointId = azapi_resource.endpoint.id
      references = {
        applicationInsights = [{ name = "applicationInsights", resourceId = azurerm_application_insights.pulse.id }]
      }
      directDataSources = {
        otelTraces = [{
          name                           = "otelTraces"
          streams                        = local.trace_streams
          enrichWithResourceAttributes   = ["*"]
          enrichWithReference            = "applicationInsights"
          replaceResourceIdWithReference = true
        }]
        otelLogs = [{
          name                           = "otelLogs"
          streams                        = local.log_streams
          enrichWithResourceAttributes   = ["*"]
          enrichWithReference            = "applicationInsights"
          replaceResourceIdWithReference = true
        }]
      }
      destinations = {
        logAnalytics = [{ name = "workspace", workspaceResourceId = local.workspace_id }]
      }
      dataFlows = [{ streams = concat(local.log_streams, local.trace_streams), destinations = ["workspace"] }]
    }
  }
  response_export_values = ["properties.immutableId"]
  lifecycle { prevent_destroy = true }
}

# The collector may post to this rule and nothing else.
resource "azurerm_role_assignment" "collector" {
  scope                = azapi_resource.rule.id
  role_definition_name = "Monitoring Metrics Publisher"
  principal_id         = data.azapi_resource.collector.output.identity.principalId
  principal_type       = "ServicePrincipal"
}

# ADR-0040 D3 keeps traces and logs for 90 days; the rest of the workspace keeps 30.
resource "azapi_update_resource" "retention" {
  for_each  = toset(["OTelSpans", "OTelEvents", "OTelResources", "OTelLogs"])
  type      = "Microsoft.OperationalInsights/workspaces/tables@2023-09-01"
  name      = each.key
  parent_id = local.workspace_id
  body      = { properties = { retentionInDays = 90 } }
}
