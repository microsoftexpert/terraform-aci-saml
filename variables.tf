variable "saml_provider" {
  description = <<-EOT
    The ACI SAML provider to manage (resource aci_saml_provider, class aaaSamlProvider,
    DN uni/userext/samlext/samlprovider-{name}).

    A SAML provider is an identity-provider (IdP) binding in the AAA authentication
    realm — one external SAML IdP (ADFS, Okta, Ping Identity, or a generic SAML 2.0
    IdP) that APIC can federate logins to. It sits directly under the fabric-wide
    SAML extension container (uni/userext/samlext), not under a tenant. The minimal
    call (only `name`) produces the safe object: no metadata URL or certificate is
    configured (the provider is inert until wired to an IdP), the annotation is
    preserved for identifiability, and every signing/encryption posture flag defaults
    to the provider's own secure default (assertions/requests/response signed and
    assertions encrypted).

    object({
      name                      = string                                    # REQUIRED. Provider name; immutable — a change forces replacement. 1-64 chars.
      entity_id                 = optional(string, null)                    # Service-provider (APIC) SAML entity identifier presented to the IdP.
      metadata_url              = optional(string, null)                    # IdP-supplied SAML metadata endpoint URL.
      https_proxy               = optional(string, null)                    # HTTPS proxy URL used to reach the IdP's metadata endpoint.
      gui_banner_message        = optional(string, null)                    # Message shown on the APIC GUI login redirect banner.
      id_p                      = optional(string, "adfs")                  # Identity-provider type. One of: adfs | okta | "ping identity".
      monitor_server            = optional(string, "disabled")              # Periodic IdP reachability monitoring. One of: disabled | enabled.
      monitoring_user           = optional(string, "default")               # Username used for periodic monitoring.
      retries                   = optional(number, 1)                       # Monitoring retry count on failure. 1-5.
      timeout                   = optional(number, 5)                       # Monitoring attempt timeout, seconds. 5-60.
      sig_alg                   = optional(string, "SIG_RSA_SHA256")        # SAML signature algorithm. One of: SIG_RSA_SHA1 | SIG_RSA_SHA224 | SIG_RSA_SHA256 | SIG_RSA_SHA384 | SIG_RSA_SHA512.
      want_assertions_encrypted = optional(bool, true)                      # Require the IdP to encrypt SAML assertions.
      want_assertions_signed    = optional(bool, true)                      # Require signed assertions inside the SAML response.
      want_requests_signed      = optional(bool, true)                      # Sign outbound SAML auth requests.
      want_response_signed      = optional(bool, true)                      # Require the IdP to sign the SAML response message.
      tp                        = optional(string, null)                    # IdP Certificate Authority certificate (PEM), used to validate signed/encrypted SAML payloads.
      annotation                = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias                = optional(string, null)                    # Display alias shown in the APIC GUI.
      description               = optional(string, null)                    # Free-form description.
      relation_to_provider_reachability_epp_dn = optional(string, null)     # DN of a Provider Reachability EPP (class fvAREpP) this provider is reachable through — classic flat relation (relation_aaa_rs_prov_to_epp).
      relation_to_attachable_target_group_dn   = optional(string, null)     # DN of an Attachable Target Group (class fvATg) this provider is scoped to — classic flat relation (relation_aaa_rs_sec_prov_to_epg).
    })
  EOT

  type = object({
    name                                     = string
    entity_id                                = optional(string, null)
    metadata_url                             = optional(string, null)
    https_proxy                              = optional(string, null)
    gui_banner_message                       = optional(string, null)
    id_p                                     = optional(string, "adfs")
    monitor_server                           = optional(string, "disabled")
    monitoring_user                          = optional(string, "default")
    retries                                  = optional(number, 1)
    timeout                                  = optional(number, 5)
    sig_alg                                  = optional(string, "SIG_RSA_SHA256")
    want_assertions_encrypted                = optional(bool, true)
    want_assertions_signed                   = optional(bool, true)
    want_requests_signed                     = optional(bool, true)
    want_response_signed                     = optional(bool, true)
    tp                                       = optional(string, null)
    annotation                               = optional(string, "orchestrator:terraform")
    name_alias                               = optional(string, null)
    description                              = optional(string, null)
    relation_to_provider_reachability_epp_dn = optional(string, null)
    relation_to_attachable_target_group_dn   = optional(string, null)
  })

  validation {
    condition     = length(var.saml_provider.name) >= 1 && length(var.saml_provider.name) <= 64
    error_message = "saml_provider.name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.saml_provider.name))
    error_message = "saml_provider.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
  validation {
    condition     = contains(["adfs", "okta", "ping identity"], var.saml_provider.id_p)
    error_message = "saml_provider.id_p must be one of: adfs, okta, \"ping identity\"."
  }
  validation {
    condition     = contains(["disabled", "enabled"], var.saml_provider.monitor_server)
    error_message = "saml_provider.monitor_server must be one of: disabled, enabled."
  }
  validation {
    condition     = contains(["SIG_RSA_SHA1", "SIG_RSA_SHA224", "SIG_RSA_SHA256", "SIG_RSA_SHA384", "SIG_RSA_SHA512"], var.saml_provider.sig_alg)
    error_message = "saml_provider.sig_alg must be one of: SIG_RSA_SHA1, SIG_RSA_SHA224, SIG_RSA_SHA256, SIG_RSA_SHA384, SIG_RSA_SHA512."
  }
  validation {
    condition     = var.saml_provider.retries >= 1 && var.saml_provider.retries <= 5
    error_message = "saml_provider.retries must be between 1 and 5."
  }
  validation {
    condition     = var.saml_provider.timeout >= 5 && var.saml_provider.timeout <= 60
    error_message = "saml_provider.timeout must be between 5 and 60 (seconds)."
  }
}

variable "saml_provider_key" {
  type        = string
  description = <<-EOT
    Sensitive. The AAA provider database password (aci_saml_provider.key) — a shared
    secret used internally by the AAA provider database entry created alongside the
    SAML provider. Accepted only as a sensitive input; prefer provisioning it from a
    secrets manager (e.g. via an ephemeral/ -tfvars sourced from vault tooling) rather
    than a literal in version control. `null` (the default) leaves the field
    unmanaged.
  EOT
  default     = null
  sensitive   = true
}

variable "saml_provider_monitoring_password" {
  type        = string
  description = <<-EOT
    Sensitive. The password used for periodic IdP reachability monitoring
    (aci_saml_provider.monitoring_password), paired with `saml_provider.monitoring_user`.
    Only meaningful when `saml_provider.monitor_server = "enabled"`. Accepted only as a
    sensitive input; `null` (the default) leaves the field unmanaged.
  EOT
  default     = null
  sensitive   = true
}

variable "provider_groups" {
  description = <<-EOT
    SAML provider groups (resource aci_saml_provider_group, class aaaSamlProviderGroup,
    DN uni/userext/samlext/samlprovidergroup-{name}) to manage alongside this SAML
    provider, as a map keyed by a stable natural key (typically the group name). A
    provider group is a fabric-wide login-domain construct that sits directly under
    the same SAML extension container as the provider (uni/userext/samlext) — it is
    not nested under the provider's own DN, and the live provider schema exposes no
    typed membership relation between a group and its member providers; group
    membership is completed on the login-domain side. Empty (the default) manages no
    provider groups.

    map(object({
      name        = string                                     # REQUIRED. Group name; immutable — a change forces replacement. 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
    }))
  EOT

  type = map(object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, g in var.provider_groups : length(g.name) >= 1 && length(g.name) <= 64
    ])
    error_message = "Every provider_groups[*].name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition = alltrue([
      for k, g in var.provider_groups : can(regex("^[a-zA-Z0-9_.:-]+$", g.name))
    ])
    error_message = "Every provider_groups[*].name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
}
