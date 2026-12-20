# Synthetic IDs only. Every provider is mocked; no Azure login/backend.
mock_provider "azurerm" {
  mock_resource "azurerm_application_insights" {
    defaults = {
      id = "/subscriptions/00000000-0000-4000-8000-000000000001/resourceGroups/rg-hd-pulse-dev/providers/Microsoft.Insights/components/appi-hd-pulse-dev"
    }
  }
}
mock_provider "azapi" {
  mock_data "azapi_resource" {
    defaults = {
      output = { identity = { principalId = "00000000-0000-4000-8000-000000000004" } }
    }
  }
}
run "private_store_without_keys" {
  command = plan
  assert {
    condition     = !azurerm_application_insights.pulse.local_authentication_enabled && endswith(azurerm_application_insights.pulse.workspace_id, "/workspaces/log-hd-shared-dev")
    error_message = "Application Insights reads the shared workspace and accepts no key."
  }
}
run "least_access" {
  command = plan
  assert {
    condition     = azurerm_role_assignment.collector.role_definition_name == "Monitoring Metrics Publisher" && azurerm_role_assignment.collector.principal_id == "00000000-0000-4000-8000-000000000004"
    error_message = "Only the collector's own identity may send."
  }
}
run "traces_and_logs_only" {
  command = plan
  assert {
    condition     = toset(keys(azapi_resource.rule.body.properties.directDataSources)) == toset(["otelLogs", "otelTraces"]) && toset(keys(azapi_resource.rule.body.properties.dataSources)) == toset(["otelLogs", "otelTraces"])
    error_message = "Azure refuses the rule unless both source lists name the same signals."
  }
}
run "ninety_days" {
  command = plan
  assert {
    condition     = length(azapi_update_resource.retention) == 4 && alltrue([for table in azapi_update_resource.retention : table.body.properties == { retentionInDays = 90, totalRetentionInDays = 90 }])
    error_message = "ADR-0040 keeps traces and logs for 90 days."
  }
}
