variable "subscription_id" {
  description = "Explicit target subscription; tests use synthetic IDs."
  type        = string
}

variable "tenant_id" {
  description = "Workforce tenant."
  type        = string
}

variable "operator_object_id" {
  description = "The one human who sets the vault's secrets."
  type        = string
  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.operator_object_id))
    error_message = "Supply the existing operator object UUID."
  }
}
