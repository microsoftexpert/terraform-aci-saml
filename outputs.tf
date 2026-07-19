output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the SAML provider —
    uni/userext/samlext/samlprovider-{name}. This is the primary cross-module
    reference for the identity-provider binding this module manages.
  EOT
  value       = aci_saml_provider.this.id
}

output "name" {
  description = "The SAML provider name (aaaSamlProvider.name)."
  value       = aci_saml_provider.this.name
}

output "provider_group_dns" {
  description = "Map of provider_groups key => provider group DN (aaaSamlProviderGroup) for every managed group."
  value       = { for k, g in aci_saml_provider_group.this : k => g.id }
}

output "provider_group_names" {
  description = "Map of provider_groups key => provider group name for every managed group."
  value       = { for k, g in aci_saml_provider_group.this : k => g.name }
}
