resource "azurerm_resource_group" "rg" {
  name     = var.resource-group-name
  location = var.location
}

resource "azurerm_service_plan" "plan" {
  name                = "example-appserviceplan"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  os_type             = "Windows"
  sku_name            = var.sku-name
}

resource "azurerm_mssql_server" "sqldb" {
  name                         = var.sql-server-name
  resource_group_name          = azurerm_resource_group.rg.name
  location                     = azurerm_resource_group.rg.location
  version                      = "12.0"
  minimum_tls_version          = "1.2"
  administrator_login          = var.sql-admin-login
  administrator_login_password = var.sql-admin-password
}

resource "azurerm_mssql_database" "db" {
  name        = var.sql-database-name
  server_id   = azurerm_mssql_server.sqldb.id
  collation   = "SQL_Latin1_General_CP1_CI_AS"
  sku_name    = "Basic"
  max_size_gb = 1

  tags = {
    environment = "production"
  }
}

resource "azurerm_mssql_firewall_rule" "allow_azure_services" {
  name             = "AllowAllWindowsAzureIps"
  server_id        = azurerm_mssql_server.sqldb.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_windows_web_app" "app-service" {
  name                = var.app-service-name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  service_plan_id     = azurerm_service_plan.plan.id
  https_only          = true

  identity {
    type = "SystemAssigned"
  }

  site_config {
    always_on                         = !contains(["F1", "Free", "D1", "Shared"], var.sku-name)
    http2_enabled                     = true
    minimum_tls_version               = "1.2"
    ftps_state                        = "FtpsOnly"
    health_check_path                 = "/health"
    health_check_eviction_time_in_min = 5

    application_stack {
      current_stack  = "dotnet"
      dotnet_version = "v10.0"
    }
  }

  logs {
    detailed_error_messages = true
    failed_request_tracing  = true

    http_logs {
      file_system {
        retention_in_days = 7
        retention_in_mb   = 35
      }
    }
  }

  app_settings = {
    "ASPNETCORE_ENVIRONMENT" = "Production"
  }

  connection_string {
    name  = "WebAppContext"
    type  = "SQLAzure"
    value = "Data Source=tcp:${azurerm_mssql_server.sqldb.fully_qualified_domain_name},1433;Initial Catalog=${azurerm_mssql_database.db.name};User Id=${azurerm_mssql_server.sqldb.administrator_login};Password=${azurerm_mssql_server.sqldb.administrator_login_password};Encrypt=True;TrustServerCertificate=False;"
  }
}

output "web_app_url" {
  value       = "https://${azurerm_windows_web_app.app-service.default_hostname}/"
  description = "Default HTTPS URL of the deployed Web App"
}
