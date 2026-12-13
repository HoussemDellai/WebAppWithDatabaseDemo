#Requires -Modules Pester, Az.Resources, Az.Websites, Az.Sql, Az.Storage

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [string] $ResourceGroupName
)

Describe "Resource Group Tests" -Tag "AzureInfrastructure" {
    Context "Resource Groups" {
        It "Main Resource Group '$ResourceGroupName' should exist" {
            $rg = Get-AzResourceGroup -Name $ResourceGroupName -ErrorAction SilentlyContinue
            $rg | Should -Not -BeNullOrEmpty
        }
    }
}

Describe "Azure Web App Tests" -Tag "AzureInfrastructure" {
    BeforeAll {
        $script:webApps = @(Get-AzWebApp -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue)
    }

    It "At least one Azure Web App should exist in '$ResourceGroupName'" {
        $script:webApps.Count | Should -BeGreaterThan 0
    }

    It "All Azure Web Apps should enforce HTTPS only" {
        foreach ($webApp in $script:webApps) {
            $webApp.HttpsOnly | Should -BeTrue
        }
    }
}

Describe "Azure SQL Tests" -Tag "AzureInfrastructure" {
    BeforeAll {
        $script:sqlServers = @(Get-AzSqlServer -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue)
    }

    It "At least one Azure SQL Server should exist in '$ResourceGroupName'" {
        $script:sqlServers.Count | Should -BeGreaterThan 0
    }

    It "All user SQL Databases should have Transparent Data Encryption (TDE) enabled" {
        foreach ($sqlServer in $script:sqlServers) {
            $sqlDatabases = @(Get-AzSqlDatabase -ServerName $sqlServer.ServerName -ResourceGroupName $ResourceGroupName |
                Where-Object { $_.DatabaseName -ne 'master' })

            $sqlDatabases.Count | Should -BeGreaterThan 0

            foreach ($sqlDatabase in $sqlDatabases) {
                $tdeStatus = Get-AzSqlDatabaseTransparentDataEncryption `
                    -ServerName $sqlServer.ServerName `
                    -DatabaseName $sqlDatabase.DatabaseName `
                    -ResourceGroupName $ResourceGroupName

                $tdeStatus.State | Should -Be "Enabled"
            }
        }
    }
}

Describe "Storage Account Tests" -Tag "AzureInfrastructure" {
    BeforeAll {
        $script:storageAccounts = @(Get-AzStorageAccount -ResourceGroupName $ResourceGroupName -ErrorAction SilentlyContinue)
    }

    It "Any provisioned Storage Accounts should have Blob encryption enabled" {
        foreach ($storageAccount in $script:storageAccounts) {
            $storageAccount.Encryption.Services.Blob.Enabled | Should -BeTrue
        }
    }
}
