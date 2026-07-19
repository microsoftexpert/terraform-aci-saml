# ── Keystone: the SAML provider ─────────────────────────────────────────────────
# The SAML provider (aaaSamlProvider) is a fabric-wide AAA authentication-realm
# object; its id is the Distinguished Name uni/userext/samlext/samlprovider-{name}.
# It sits directly under uni/userext/samlext — there is no parent tenant/domain DN
# variable, and the live provider schema exposes no parent_dn attribute for this
# resource. `name` is immutable — a change forces a new provider.
resource "aci_saml_provider" "this" {
  name = var.saml_provider.name

  entity_id          = var.saml_provider.entity_id
  metadata_url       = var.saml_provider.metadata_url
  https_proxy        = var.saml_provider.https_proxy
  gui_banner_message = var.saml_provider.gui_banner_message
  id_p               = var.saml_provider.id_p
  monitor_server     = var.saml_provider.monitor_server
  monitoring_user    = var.saml_provider.monitoring_user

  # Numeric range fields are exposed as string attributes by the provider; the
  # module surfaces them as number for ergonomics and plan-time range validation.
  retries = tostring(var.saml_provider.retries)
  timeout = tostring(var.saml_provider.timeout)

  sig_alg = var.saml_provider.sig_alg

  # SAML signing/encryption posture. Surfaced as bool and rendered to the
  # provider's "yes"/"no" strings.
  want_assertions_encrypted = var.saml_provider.want_assertions_encrypted ? "yes" : "no"
  want_assertions_signed    = var.saml_provider.want_assertions_signed ? "yes" : "no"
  want_requests_signed      = var.saml_provider.want_requests_signed ? "yes" : "no"
  want_response_signed      = var.saml_provider.want_response_signed ? "yes" : "no"

  tp = var.saml_provider.tp

  # Secrets — accepted only as dedicated sensitive inputs, never part of the typed
  # object above, and never emitted as outputs.
  key                 = var.saml_provider_key
  monitoring_password = var.saml_provider_monitoring_password

  # Metadata tail.
  annotation  = var.saml_provider.annotation
  name_alias  = var.saml_provider.name_alias
  description = var.saml_provider.description

  # Classic flat relation attributes (this resource has not been migrated to typed
  # relation_to_* attributes). Null leaves each relation unmanaged.
  relation_aaa_rs_prov_to_epp     = var.saml_provider.relation_to_provider_reachability_epp_dn
  relation_aaa_rs_sec_prov_to_epg = var.saml_provider.relation_to_attachable_target_group_dn
}

# ── Provider groups (login-domain SAML provider groups) ─────────────────────────
# One aci_saml_provider_group (aaaSamlProviderGroup) per entry, iterated with
# for_each over a keyed map so inserts/removals never churn the whole set. Each
# group's DN (uni/userext/samlext/samlprovidergroup-{name}) sits alongside the
# provider under the same SAML extension container — it is NOT nested under the
# keystone's own DN, and the resource takes no parent_dn attribute.
resource "aci_saml_provider_group" "this" {
  for_each = var.provider_groups

  name        = each.value.name
  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}
