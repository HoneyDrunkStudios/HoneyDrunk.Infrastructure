output "traces_endpoint" {
  description = "HoneyDrunk:AzureMonitor:TracesEndpoint for the collector. An address, not a credential."
  value       = "${azapi_resource.endpoint.output.properties.logsIngestion.endpoint}/datacollectionRules/${azapi_resource.rule.output.properties.immutableId}/streams/Microsoft-OTLP-Traces/otlp/v1/traces"
}

output "logs_endpoint" {
  description = "HoneyDrunk:AzureMonitor:LogsEndpoint for the collector. An address, not a credential."
  value       = "${azapi_resource.endpoint.output.properties.logsIngestion.endpoint}/datacollectionRules/${azapi_resource.rule.output.properties.immutableId}/streams/Microsoft-OTLP-Logs/otlp/v1/logs"
}
