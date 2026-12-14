rg_name = input('resource_group_name', value: 'WebAppWithDatabase', description: 'Expected Azure Resource Group name')

control 'azurerm_resource_groups' do
  describe azurerm_resource_groups do
    its('names') { should include rg_name }
  end
end
