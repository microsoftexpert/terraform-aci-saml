# SCOPE.md — terraform-aci-saml

## Design intent

This module manages a Cisco ACI **SAML provider** (`aci_saml_provider`, class `aaaSamlProvider`, DN
`uni/userext/samlext/samlprovider-{name}`) — an external identity-provider (IdP) binding in the fabric-wide
AAA authentication realm — together with the **SAML provider groups** (`aci_saml_provider_group`, class
`aaaSamlProviderGroup`, DN `uni/userext/samlext/samlprovidergroup-{name}`) that a login domain selects
alongside it. Both objects sit directly under the fabric's SAML extension container
(`uni/userext/samlext`); neither takes a tenant or any other parent DN. They are authored together because
they are provisioned and reviewed as one unit when standing up SAML federation for APIC — the provider
supplies the IdP binding, and the provider group is the object a login domain references to activate it —
even though the live schema exposes no DN nesting or typed membership relation between the two.

## In scope

- `aci_saml_provider.this` — the SAML provider (single keystone): IdP identity/metadata (`entity_id`,
  `metadata_url`, `https_proxy`, `id_p`, `gui_banner_message`), signing/encryption posture
  (`sig_alg`, `want_assertions_encrypted`, `want_assertions_signed`, `want_requests_signed`,
  `want_response_signed`), reachability monitoring (`monitor_server`, `monitoring_user`, `retries`,
  `timeout`), the CA certificate (`tp`), the metadata tail, and the two classic flat relations
  (`relation_aaa_rs_prov_to_epp`, `relation_aaa_rs_sec_prov_to_epg`).
- `aci_saml_provider_group.this` — SAML provider groups, created with `for_each` over a typed
  `provider_groups` map keyed by a stable natural key (typically the group name).
- The two credential-bearing fields (`key`, `monitoring_password`) as dedicated `sensitive = true` inputs,
  kept out of the main typed object.

## Out of scope / consumed by DN

- Any Provider Reachability EPP (class `fvAREpP`) referenced by
  `relation_to_provider_reachability_epp_dn` — owned by its own access-policy module and consumed by DN.
- Any Attachable Target Group (class `fvATg`) referenced by `relation_to_attachable_target_group_dn` —
  owned by its own module and consumed by DN.
- The login domain that selects a provider group to activate SAML authentication — not modeled here; the
  live schema exposes no membership relation linking a provider group to its member providers, so that
  wiring is completed on the login-domain object, out of this module's scope.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `saml_provider` | `object({...})` | caller (IdP identity/metadata, signing posture, monitoring, metadata tail, classic relations) |
| `saml_provider_key` | `string` (sensitive) | caller, provisioned out of band |
| `saml_provider_monitoring_password` | `string` (sensitive) | caller, provisioned out of band |
| `provider_groups` | `map(object({...}))` | caller |

The SAML provider and its provider groups are fabric-root objects under `uni/userext/samlext` — this module
takes **no** parent DN, and it never takes credentials or the APIC URL (those are provider/caller
configuration).

## 🔑 Required APIC Roles & Privileges

- **Create / delete a SAML provider or provider group:** the `admin` role (or a custom role with **AAA**
  write privilege — `aaa` domain) in the `all` security domain. AAA authentication-realm objects are
  fabric-wide administrative constructs; they are not tenant-scoped and are not delegable to a
  tenant-admin role.
- **Referenced Provider Reachability EPP / Attachable Target Group:** **read** on the object targeted by
  `relation_to_provider_reachability_epp_dn` / `relation_to_attachable_target_group_dn`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider
  configured and authenticated by the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust — the provider's own default
  (`insecure = true`) is not a safe steady state.
- The external IdP (ADFS, Okta, Ping Identity, or a generic SAML 2.0 IdP) is already configured to trust
  APIC as a service provider, and its metadata URL / CA certificate is available before `metadata_url` /
  `tp` are set.
- If `relation_to_provider_reachability_epp_dn` or `relation_to_attachable_target_group_dn` is set, the
  referenced object must exist so the provider's DN validation passes.
- A login domain (managed elsewhere) that selects the provider group(s) this module creates, to actually
  activate SAML-based authentication for APIC logins.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | SAML provider DN (`uni/userext/samlext/samlprovider-{name}`) | login-domain configuration, audit |
| `name` | SAML provider name | composition / audit |
| `provider_group_dns` | Map of `provider_groups` key → provider group DN | login-domain configuration |
| `provider_group_names` | Map of `provider_groups` key → provider group name | composition / audit |

## Provider gotchas

- `name` is immutable (force-new) on both `aci_saml_provider` and `aci_saml_provider_group` — a rename
  replaces the object.
- Both resources are **classic (SDKv2)** in this provider line: enum arguments (`id_p`, `monitor_server`,
  `sig_alg`, `want_assertions_encrypted`, `want_assertions_signed`, `want_requests_signed`,
  `want_response_signed`) reject invalid values with `expected X to be one of [...], got ...` at plan time,
  and the classic flat `relation_aaa_rs_prov_to_epp` / `relation_aaa_rs_sec_prov_to_epg` string attributes
  are used directly — there is no migrated typed `relation_to_*` shape for this resource.
- `retries` and `timeout` are string-typed range fields in the live schema (`"1"`-`"5"` and `"5"`-`"60"`);
  this module surfaces them as `number` and converts with `tostring()`, with plan-time range validation
  (the provider does not reject out-of-range values client-side).
- `want_assertions_encrypted` / `want_assertions_signed` / `want_requests_signed` / `want_response_signed`
  are `yes`/`no` strings in the provider; the module surfaces them as `bool` and renders them.
- `key` and `monitoring_password` are credential-bearing fields; they are accepted only as dedicated
  `sensitive = true` variables (`saml_provider_key`, `saml_provider_monitoring_password`), never part of the
  main typed object, and never emitted as outputs.
- Neither resource takes a `parent_dn` (or a deprecated `tenant_dn`) attribute — both are created directly
  under `uni/userext/samlext`, so this module accepts no parent DN input.
- `validate_relation_dn` (provider default `true`) fails apply if either classic relation targets a DN that
  does not exist.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_saml_provider.this` and provider groups
  are a `for_each` map keyed by a stable natural key (never `count`), so adding a group never churns the
  set — even though, unlike a typical composite child, the group's DN does not nest under the keystone's
  own DN.
- Per this suite's secure-by-default convention, the minimal call leaves the provider inert (no metadata URL
  or certificate configured) while preserving the strict provider defaults for signing and encryption
  (`want_assertions_encrypted`, `want_assertions_signed`, `want_requests_signed`, `want_response_signed` all
  `true`) — nothing is silently loosened.
- Per this suite's secrets convention, `key` and `monitoring_password` are modeled as separate
  `sensitive = true` inputs outside the main typed object (Terraform variable sensitivity applies at the
  variable level, not per nested attribute) and are never surfaced in outputs.
- Per this suite's type-is-the-contract convention, every closed enum is validated at plan time using the
  values confirmed against the live provider schema, and numeric range fields are surfaced as `number` with
  matching `validation` blocks.
- Per this suite's identity convention, the SAML provider `id` (its DN) is emitted first, followed by maps
  of provider-group DNs and names, for downstream (login-domain) wiring.
