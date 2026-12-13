# Selenium UI Tests (.NET 10 + Selenium 4)

End-to-end browser UI tests for `WebApp` using **MSTest** and **Selenium WebDriver 4** (headless Chrome managed automatically via Selenium Manager).

## Prerequisites

- .NET 10 SDK (`10.0.x`)
- Google Chrome installed on the test machine / CI agent
- A running `WebApp` instance (default URL in `.runsettings`: `https://localhost:7048/`)

## Running Locally

1. Start `WebApp` in another terminal (using SQLite if SQL Server LocalDB is not installed):

   ```powershell
   dotnet run --project WebApp/WebApp.csproj -- --DatabaseProvider=Sqlite --ConnectionStrings:WebAppContext="Data Source=local-ui-test.db" --Database:EnsureCreatedOnStartup=true --urls="https://localhost:7048"
   ```

2. Run the Selenium UI tests:

   ```powershell
   dotnet test SeleniumUiTests/SeleniumUiTests.csproj --settings SeleniumUiTests/.runsettings
   ```

## Overriding Target URL (CI/CD)

Override `webAppUrl` at test time via CLI parameters or the `WEBAPP_URL` environment variable:

```powershell
dotnet test SeleniumUiTests/SeleniumUiTests.csproj --settings SeleniumUiTests/.runsettings -- TestRunParameters.Parameter(name=\"webAppUrl\",value=\"https://your-webapp.azurewebsites.net/\")
```
