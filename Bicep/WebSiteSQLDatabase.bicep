@minLength(1)
@description('Name of the App Service Plan')
param hostingPlanName string

@allowed([
  'F1'
  'D1'
  'B1'
  'B2'
  'B3'
  'S1'
  'S2'
  'S3'
  'P1'
  'P2'
  'P3'
  'P4'
  'P1v2'
  'P2v2'
  'P3v2'
  'P1v3'
  'P2v3'
  'P3v3'
])
@description('App Service Plan pricing tier and size')
param skuName string = 'F1'

@minValue(1)
@description('App Service Plan instance count')
param skuCapacity int = 1

@description('Azure SQL logical server administrator login')
param administratorLogin string

@secure()
@description('Azure SQL logical server administrator password')
param administratorLoginPassword string

@description('Azure SQL Database name')
param databaseName string

@description('SQL Database collation')
param collation string = 'SQL_Latin1_General_CP1_CI_AS'

@allowed([
  'Basic'
  'Standard'
  'Premium'
])
@description('SQL Database edition / SKU tier')
param edition string = 'Basic'

@description('Maximum SQL Database size in bytes')
param maxSizeBytes string = '1073741824'

@allowed([
  'Basic'
  'S0'
  'S1'
  'S2'
  'P1'
  'P2'
  'P3'
])
@description('SQL Database service objective / SKU name')
param requestedServiceObjectiveName string = 'Basic'

@description('Azure Web App name')
param webSiteName string

@description('Azure SQL logical server name')
param sqlserverName string

@description('Azure region for all resources')
param location string = resourceGroup().location

var supportsAlwaysOn = !(skuName == 'F1' || skuName == 'D1')

resource sqlServer 'Microsoft.Sql/servers@2023-08-01' = {
  name: sqlserverName
  location: location
  tags: {
    displayName: 'SqlServer'
  }
  properties: {
    version: '12.0'
    minimalTlsVersion: '1.2'
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
  }
}

resource sqlDatabase 'Microsoft.Sql/servers/databases@2023-08-01' = {
  parent: sqlServer
  name: databaseName
  location: location
  tags: {
    displayName: 'Database'
  }
  sku: {
    name: requestedServiceObjectiveName
    tier: edition
  }
  properties: {
    collation: collation
    maxSizeBytes: int(maxSizeBytes)
  }
}

resource allowAzureIps 'Microsoft.Sql/servers/firewallRules@2023-08-01' = {
  parent: sqlServer
  name: 'AllowAllWindowsAzureIps'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}

resource hostingPlan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: hostingPlanName
  location: location
  kind: 'app'
  tags: {
    displayName: 'HostingPlan'
  }
  sku: {
    name: skuName
    capacity: skuCapacity
  }
  properties: {}
}

resource webSite 'Microsoft.Web/sites@2023-12-01' = {
  name: webSiteName
  location: location
  kind: 'app'
  identity: {
    type: 'SystemAssigned'
  }
  tags: {
    'hidden-related:${resourceGroup().id}/providers/Microsoft.Web/serverfarms/${hostingPlanName}': 'empty'
    displayName: 'Website'
  }
  properties: {
    serverFarmId: hostingPlan.id
    httpsOnly: true
    siteConfig: {
      netFrameworkVersion: 'v10.0'
      http20Enabled: true
      minTlsVersion: '1.2'
      ftpsState: 'FtpsOnly'
      healthCheckPath: '/health'
      httpLoggingEnabled: true
      detailedErrorLoggingEnabled: true
      requestTracingEnabled: true
      alwaysOn: supportsAlwaysOn
    }
  }
}

resource webSiteMetadata 'Microsoft.Web/sites/config@2023-12-01' = {
  parent: webSite
  name: 'metadata'
  properties: {
    CURRENT_STACK: 'dotnet'
  }
}

resource webSiteConnectionStrings 'Microsoft.Web/sites/config@2023-12-01' = {
  parent: webSite
  name: 'connectionstrings'
  properties: {
    WebAppContext: {
      value: 'Data Source=tcp:${sqlServer.properties.fullyQualifiedDomainName},1433;Initial Catalog=${databaseName};User Id=${administratorLogin};Password=${administratorLoginPassword};Encrypt=True;TrustServerCertificate=False;'
      type: 'SQLAzure'
    }
  }
}

output webAppName string = webSite.name
output webAppUrl string = 'https://${webSite.properties.defaultHostName}/'
output sqlServerFqdn string = sqlServer.properties.fullyQualifiedDomainName
