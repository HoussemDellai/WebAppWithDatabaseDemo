variable "resource-group-name" {
  type        = string
  default     = "terraform-resource-group1"
  description = "The name of the Azure Resource Group"
}

variable "app-service-name" {
  type        = string
  default     = "terraform-app-service"
  description = "The name of the Azure Web App"
}

variable "location" {
  type        = string
  default     = "West Europe"
  description = "The Azure region where all resources in this example should be created"
}

variable "sku-name" {
  type        = string
  default     = "S1"
  description = "The SKU name for the App Service Plan (e.g., F1, B1, S1, P1v3)"
}

variable "sql-server-name" {
  type        = string
  default     = "terraform-sqlserver"
  description = "The globally unique name of the Azure SQL logical server"
}

variable "sql-database-name" {
  type        = string
  default     = "EmployeesDB"
  description = "The name of the Azure SQL Database"
}

variable "sql-admin-login" {
  type        = string
  default     = "houssem"
  description = "The administrator login name for the Azure SQL logical server"
}

variable "sql-admin-password" {
  type        = string
  default     = "@Aa123456"
  sensitive   = true
  description = "The administrator login password for the Azure SQL logical server (override via TF_VAR_sql-admin-password in real deployments)"
}