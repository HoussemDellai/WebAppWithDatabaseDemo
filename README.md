# WebAppWithDatabaseDemo (.NET 10)

Sample **ASP.NET Core 10.0 MVC** application with an **Azure SQL Database (`Microsoft.Build.Sql` DACPAC)**, **MSTest unit & integration tests**, **headless Selenium 4 UI tests**, and **Infrastructure as Code (ARM, Bicep, and Terraform `azurerm` v5)** for demonstrating end-to-end CI/CD pipelines with **Azure DevOps Pipelines** and **GitHub Actions**.

<table>
  <tr>
    <td>GitHub Actions CI</td>
    <td>Azure Pipelines Build</td>
    <td>Release - Dev</td>
    <td>Release - Test</td>
    <td>Release - Prod</td>
  </tr>
  <tr>
    <td>
      <img src="https://github.com/HoussemDellai/WebAppWithDatabaseDemo/actions/workflows/dotnetcore.actions.yml/badge.svg" alt="GitHub Actions CI"/>
    </td>
    <td>
      <img src="https://houssemdellai.visualstudio.com/WebAppWithDatabaseDemo/_apis/build/status/WebAppWithDatabase-CI-mutiphase?branchName=master" alt="Azure Pipelines Build"/>
    </td>
    <td>
      <img src="https://houssemdellai.vsrm.visualstudio.com/_apis/public/Release/badge/7ac88337-9f15-48dd-ab33-a60c7a26e4a5/4/6" alt="Dev Release"/>
    </td>
    <td>
      <img src="https://houssemdellai.vsrm.visualstudio.com/_apis/public/Release/badge/7ac88337-9f15-48dd-ab33-a60c7a26e4a5/4/9" alt="Test Release"/>
    </td>
    <td>
      <img src="https://houssemdellai.vsrm.visualstudio.com/_apis/public/Release/badge/7ac88337-9f15-48dd-ab33-a60c7a26e4a5/4/10" alt="Prod Release"/>
    </td>
  </tr>
</table>

<p>
  <a href="https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FHoussemDellai%2FWebAppWithDatabaseDemo%2Fmaster%2FAzureResourceGroupDeployment%2FWebSiteSQLDatabase.json" rel="nofollow">
    <img src="https://aka.ms/deploytoazurebutton" alt="Deploy to Azure"/>
  </a>
</p>

---

## Repository Structure

| Folder / File | Description |
|---|---|
| `WebApp/` | ASP.NET Core `net10.0` MVC CRUD app with Entity Framework Core `10.0` (SQL Server + optional SQLite) and `/health` endpoint |
| `WebApp.Database/` | SDK-style SQL project (`Microsoft.Build.Sql`) producing `WebApp.Database.dacpac` cross-platform via `dotnet build` |
| `WebApp.UnitTest/` | MSTest `net10.0` unit, controller, and `WebApplicationFactory<Program>` HTTP integration tests |
| `SeleniumUiTests/` | Headless Selenium WebDriver 4 (`net10.0`) UI tests using built-in Selenium Manager |
| `AzureResourceGroupDeployment/` | Modernized ARM template (`WebSiteSQLDatabase.json`) and `Az` PowerShell deployment script |
| `Bicep/` | Equivalent Azure Bicep template (`WebSiteSQLDatabase.bicep`) and `.bicepparam` / `.parameters.json` files |
| `Terraform/` | Terraform configuration targeting `hashicorp/azurerm` `~> 5.0` |
| `InfrastructureTests/` | Post-deployment infrastructure verification tests using **Pester v5** (`Az` modules) and **Chef InSpec** |
| `01_`, `02_`, `03_azure-pipelines-*.yml` | Progressive Azure DevOps YAML CI and multi-stage CI/CD pipeline definitions |
| `.github/workflows/` | GitHub Actions workflows for `.NET 10` CI, Bicep/Terraform validation, and Microsoft Defender for DevOps |

---

## Build, Test & Run Locally

### Prerequisites
- [.NET 10 SDK (`10.0.x`)](https://dotnet.microsoft.com/download/dotnet/10.0)
- SQL Server LocalDB (optional — SQLite mode is supported out of the box when LocalDB is unavailable)

### Build & Run Unit/Integration Tests
```bash
dotnet restore WebAppWithDatabase.sln
dotnet build WebAppWithDatabase.sln --configuration Release
dotnet test WebApp.UnitTest/WebApp.UnitTest.csproj --configuration Release --no-build
```

### Run the Web App Locally
- **With SQL Server LocalDB** (default `appsettings.json`):
  ```bash
  dotnet run --project WebApp/WebApp.csproj -- --Database:EnsureCreatedOnStartup=true
  ```
- **Without SQL Server LocalDB (cross-platform SQLite mode)**:
  ```bash
  dotnet run --project WebApp/WebApp.csproj -- --DatabaseProvider=Sqlite --ConnectionStrings:WebAppContext="Data Source=employees-dev.db" --Database:EnsureCreatedOnStartup=true
  ```
- Health check endpoint: `GET /health`

---

## Deploying to Azure (ARM, Bicep, or Terraform)

Because database schema management is handled cleanly outside the application request pipeline, follow this deployment sequence in Azure:

1. **Provision Infrastructure** using one of:
   - **Bicep**: `az deployment group create --resource-group <rg> --template-file Bicep/WebSiteSQLDatabase.bicep --parameters Bicep/WebSiteSQLDatabase.bicepparam`
   - **ARM JSON**: `az deployment group create --resource-group <rg> --template-file AzureResourceGroupDeployment/WebSiteSQLDatabase.json --parameters @AzureResourceGroupDeployment/WebSiteSQLDatabase.parameters.json`
   - **Terraform (`azurerm` v5)**: `terraform -chdir=Terraform init && terraform -chdir=Terraform apply` (ensure `Microsoft.Web` and `Microsoft.Sql` resource providers are registered in your subscription)
2. **Deploy Database Schema (`DACPAC`)**: Publish `WebApp.Database/bin/Release/WebApp.Database.dacpac` to Azure SQL (`SqlPackage` or `SqlAzureDacpacDeployment@1`). *(Note: if upgrading an older demo database with `NULL` or >100-char rows in `dbo.Employee`, clean or migrate those rows before applying the tightened `NOT NULL` / length constraints.)*
3. **Deploy Web Application**: Publish `WebApp` (`dotnet publish WebApp/WebApp.csproj -c Release`) to Azure App Service.

---

## Security Note & Production Best Practices

> **Important (Course Demo Compatibility vs. Production Security):**
> This repository accompanies a training course whose labs and video walkthroughs rely on SQL Server username/password authentication (`administratorLogin` / `administratorLoginPassword` in ARM, Bicep, Terraform, and pipeline YAML files). Those sample parameters are intentionally preserved so course exercises remain reproducible.
>
> **For any real or production workload, apply these best practices instead:**
> 1. **Eliminate SQL Passwords with Managed Identity (Recommended)**: Enable a System-Assigned or User-Assigned **Managed Identity** on Azure App Service, configure a Microsoft Entra admin on Azure SQL Server, grant the App Service identity `db_datareader` / `db_datawriter` roles, and use passwordless connection strings (`Server=tcp:<server>.database.windows.net,1433;Database=EmployeesDB;Authentication=Active Directory Default;Encrypt=True;`).
> 2. **Never Commit Secrets to Source Control**: If SQL authentication is required, remove default passwords from `.parameters.json`, `.bicepparam`, `variables.tf`, and pipeline YAML. Store secrets in **Azure Key Vault** linked to **Azure DevOps Variable Groups** (or **GitHub Actions Secrets**) and pass them only at deployment time (for example, `TF_VAR_sql-admin-password`).
> 3. **Use Workload Identity Federation (OIDC)**: Configure passwordless OIDC service connections in Azure DevOps and GitHub Actions instead of long-lived client secrets.
> 4. **Restrict Network Exposure**: Replace the `0.0.0.0` (`AllowAllWindowsAzureIps`) firewall rule with **Azure Private Endpoints** and VNet Integration in production environments.

---

## Video Walkthroughs

The complete YAML CI/CD pipeline demo is available on YouTube:  
https://www.youtube.com/watch?v=X-RNXvI5_Ek&list=PLpbcUe4chE7_J_la3FlruUfAN1ec7H_bR&index=24

<a href="https://www.youtube.com/watch?v=X-RNXvI5_Ek&list=PLpbcUe4chE7_J_la3FlruUfAN1ec7H_bR&index=24">
  <img src="https://github.com/HoussemDellai/WebAppWithDatabaseDemo/blob/master/docs/Youtube-YAML-CI-CD-Pipelines.jpg?raw=true" alt="YAML CI/CD Pipelines Tutorial"/>
</a>

Classic Designer CI/CD demo:  
https://www.youtube.com/watch?v=uVne2HXkWXI&list=PLpbcUe4chE78FEvDjD9zfzSGvsdkvkkrj&index=1

<a href="https://www.youtube.com/watch?v=uVne2HXkWXI&list=PLpbcUe4chE78FEvDjD9zfzSGvsdkvkkrj&index=1">
  <img src="https://github.com/HoussemDellai/WebAppWithDatabaseDemo/blob/master/docs/Youtube-Classic-CI-CD-Pipelines.jpg?raw=true" alt="Classic CI/CD Pipelines Tutorial"/>
</a>

Pipeline architecture flow:
<img src="https://github.com/HoussemDellai/WebAppWithDatabaseDemo/blob/master/docs/CI-CD-Pipelines.jpg?raw=true" alt="CI/CD Pipelines Architecture"/>
