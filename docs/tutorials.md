# Tutorials & Pipeline Demos

This repository demonstrates end-to-end CI/CD pipelines on **Azure DevOps** and **GitHub Actions** for a **.NET 10** web application backed by **Azure SQL Database**:

- **`01_azure-pipelines-ci.yml`**: Single-job CI build, test, and `WebApp.zip` artifact publish.
- **`02_azure-pipelines-ci.yml`**: Parallel multi-job CI building the `.NET 10` web app (with SonarQube Cloud analysis), SDK-style SQL `DACPAC`, headless Selenium 4 UI tests, and ARM/Bicep/Terraform templates.
- **`03_azure-pipelines-ci-cd.yml`**: Multi-stage CI/CD pipeline (`Build_Stage` → `Dev_Stage` → `Test_Stage` → `Prod_Stage`) with ARM-TTK validation, Azure CLI What-If preview, incremental resource deployment, DACPAC schema publish, Web Deploy, and headless Selenium UI verification.
- **`.github/workflows/dotnetcore.actions.yml`**: Cross-platform Linux CI building the entire `.sln`, running unit/integration tests, auditing NuGet dependencies, and validating Bicep and Terraform (`azurerm` v5).
