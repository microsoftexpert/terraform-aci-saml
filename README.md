# 💙 Cisco ACI **SAML Provider** Terraform Module

> Manage a Cisco ACI **SAML provider** and its **provider groups** — the fabric-wide AAA authentication-realm binding to an external SAML identity provider (class `aaaSamlProvider`, DN `uni/userext/samlext/samlprovider-{name}`) and the groups (class `aaaSamlProviderGroup`) a login domain selects to activate it — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

## 🧩 Overview

This module manages an ACI SAML identity-provider binding together with its provider groups as one coherent, secure-by-default unit:

- 🪪 **The SAML provider** (`aci_saml_provider.this`) — the fabric-wide AAA authentication-realm object binding APIC to one external SAML IdP (ADFS, Okta, Ping Identity, or a generic SAML 2.0 IdP), addressed by the Distinguished Name `uni/userext/samlext/samlprovider-{name}`.
- 👥 **Provider groups** (`aci_saml_provider_group.this`, `for_each`) — the login-domain-facing objects a SAML login domain selects to activate authentication, keyed by a stable natural key (typically the group name).
- 🔏 **A strict signing/encryption posture by default** — signed assertions, signed requests, signed responses, and encrypted assertions are all required unless explicitly relaxed.
- 🔑 **Secrets kept out of the typed object** — `key` (the AAA provider database password) and `monitoring_password` are dedicated `sensitive = true` inputs, never part of the main `saml_provider` object and never emitted as outputs.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and `description` on both the provider and its groups.
- 🌐 **Fabric scope, not a tenant.** Neither object takes a parent DN — both sit directly under `uni/userext/samlext`; authentication and the APIC URL remain the caller's provider concern.

> 💡 **Why it matters:** SAML federation is a fabric-wide administrative control, not a tenant construct — a misconfigured or loosely-signed IdP binding affects every APIC login, not one tenant's blast radius. This module keeps the strict-signing posture the default, isolates the two credential-bearing fields from the rest of the typed schema, and emits the DNs a login domain needs to complete SAML activation.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  saml["terraform-aci-saml (this module)"]:::this
  prov["aaaSamlProvider - DN uni/userext/samlext/samlprovider-{name}"]:::keystone
  grp["aaaSamlProviderGroup - DN uni/userext/samlext/samlprovidergroup-{name}"]:::keystone
  epp["Provider Reachability EPP (fvAREpP) - owned elsewhere"]:::sib
  atg["Attachable Target Group (fvATg) - owned elsewhere"]:::sib
  login["Login domain (out of this catalog)"]:::ext

  apic -->|"provider configured by caller"| saml
  saml -->|"manages"| prov
  saml -->|"manages (for_each)"| grp
  prov -->|"relation_to_provider_reachability_epp_dn"| epp
  prov -->|"relation_to_attachable_target_group_dn"| atg
  grp -->|"selected by name (external config)"| login

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

Unlike most modules in this suite, the SAML provider takes no parent DN — it is a fabric-root object created directly under `uni/userext/samlext`, alongside the provider groups it is authored with here. Its two classic flat relations reference objects owned by other fabric-access modules by DN; the login domain that ultimately selects a provider group by name is a separate, external configuration surface not modeled in this catalog.

## 🧬 What this module builds

```mermaid
graph TD
  n["saml_provider.name (required, immutable)"]:::in
  idp["entity_id / metadata_url / https_proxy / id_p / gui_banner_message"]:::in
  sign["sig_alg / want_assertions_encrypted / want_assertions_signed / want_requests_signed / want_response_signed"]:::in
  mon["monitor_server / monitoring_user / retries / timeout"]:::in
  sec["saml_provider_key / saml_provider_monitoring_password (sensitive)"]:::in
  rel["relation_to_provider_reachability_epp_dn / relation_to_attachable_target_group_dn"]:::in
  meta["annotation / name_alias / description"]:::in
  pg["provider_groups (map)"]:::in
  this["aci_saml_provider.this (keystone, aaaSamlProvider)"]:::this
  child["aci_saml_provider_group.this (for_each, aaaSamlProviderGroup)"]:::this
  oid["output: id (DN)"]:::out
  onm["output: name"]:::out
  ogd["output: provider_group_dns"]:::out
  ogn["output: provider_group_names"]:::out

  n --> this
  idp --> this
  sign --> this
  mon --> this
  sec --> this
  rel --> this
  meta --> this
  pg --> child
  this --> oid
  this --> onm
  child --> ogd
  child --> ogn

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_saml_provider` | `this` | 1 (keystone) | The SAML IdP binding (`aaaSamlProvider`). |
| `aci_saml_provider_group` | `this` | 0..N (`for_each` over `provider_groups`) | Login-domain-facing SAML provider groups (`aaaSamlProviderGroup`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | Fabric-root — neither resource takes a parent DN. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`saml_provider.name` and `provider_groups[*].name` are immutable.** Changing either forces replacement of that object.
- ℹ️ **Both resources are classic (SDKv2), not migrated.** Enum arguments reject invalid values with `expected X to be one of [...], got ...` — confirmed live for `id_p` (`adfs`, `okta`, `"ping identity"`), `monitor_server` (`disabled`, `enabled`), `sig_alg` (the five `SIG_RSA_SHA*` variants), and the four `want_*` fields (`no`, `yes`). There is no typed `relation_to_*` shape here — `relation_aaa_rs_prov_to_epp` and `relation_aaa_rs_sec_prov_to_epg` are flat DN-string attributes, wired as-is.
- ⚠️ **Neither resource exposes a `parent_dn` (or a deprecated `tenant_dn`) attribute.** Both DNs are fixed under `uni/userext/samlext` — this module intentionally takes no parent DN input; do not add one.
- ℹ️ **`retries` and `timeout` are string-typed range fields in the provider** (`"1"`-`"5"`, `"5"`-`"60"`) with no client-side enum validator; this module surfaces them as `number`, validates the range at plan time, and converts with `tostring()` in `main.tf`.
- ⚠️ **`want_assertions_encrypted` / `want_assertions_signed` / `want_requests_signed` / `want_response_signed` are `yes`/`no` strings under the hood.** The module surfaces them as `bool` (default `true`, matching the provider's own secure default) and renders the string form.
- 🔒 **`key` and `monitoring_password` are credential-bearing.** They are deliberately excluded from the `saml_provider` object and modeled as separate `sensitive = true` variables (`saml_provider_key`, `saml_provider_monitoring_password`) so Terraform redacts them from plan/apply output; they are never emitted as outputs.
- ℹ️ **The live schema exposes no membership relation between a provider group and its member providers.** A provider group is created here as a standalone login-domain-facing object; wiring providers into a group is completed on the login-domain configuration, outside this module's scope.
- ⚠️ **`validate_relation_dn` (provider default `true`)** fails the apply if `relation_to_provider_reachability_epp_dn` or `relation_to_attachable_target_group_dn` targets a DN that does not exist.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify / delete a SAML provider or provider group:** the `admin` role (or a custom role with **AAA** write privilege) in the `all` security domain. AAA authentication-realm objects are fabric-wide administrative constructs and are not delegable to a tenant-scoped role.
- **Referenced Provider Reachability EPP / Attachable Target Group:** **read** on the object targeted by `relation_to_provider_reachability_epp_dn` / `relation_to_attachable_target_group_dn`.

The module never sees a credential for the *caller's* APIC session — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth). The `saml_provider_key` / `saml_provider_monitoring_password` variables are a distinct concern: secrets *of the managed object itself*, accepted only as sensitive inputs.

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller. In production, set `insecure = false` with proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- The external IdP (ADFS, Okta, Ping Identity, or a generic SAML 2.0 IdP) is already configured to trust APIC as a service provider, and its metadata URL and/or CA certificate are available before `metadata_url` / `tp` are set.
- If `relation_to_provider_reachability_epp_dn` or `relation_to_attachable_target_group_dn` is set, the referenced object already exists so the provider's DN validation passes.
- A login domain (managed outside this catalog) that selects the provider group(s) this module creates, to actually activate SAML-based authentication for APIC logins.

## 📁 Module Structure

```
terraform-aci-saml/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # saml_provider object + sensitive key/monitoring_password + provider_groups map
├── main.tf          # aci_saml_provider.this (keystone) + aci_saml_provider_group.this (for_each children)
├── outputs.tf       # id (the DN) first, then name, provider_group_dns, provider_group_names
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name         = "corp-adfs"
    entity_id    = "https://apic.example.com/saml"
    metadata_url = "https://adfs.example.com/FederationMetadata/2007-06/FederationMetadata.xml"
  }

  provider_groups = {
    "corp-adfs-group" = { name = "corp-adfs-group" }
  }
}

output "saml_provider_dn" {
  value = module.saml.id # reference this when completing login-domain configuration
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `saml_provider` | `object({...})` | caller (IdP identity/metadata, signing posture, monitoring, metadata tail, classic relations) |
| `saml_provider_key` | `string` (sensitive) | caller, provisioned out of band |
| `saml_provider_monitoring_password` | `string` (sensitive) | caller, provisioned out of band |
| `provider_groups` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | SAML provider DN (`uni/userext/samlext/samlprovider-{name}`) — primary reference | login-domain configuration, audit |
| `name` | SAML provider name | composition / audit |
| `provider_group_dns` | Map of `provider_groups` key → provider group DN | login-domain configuration |
| `provider_group_names` | Map of `provider_groups` key → provider group name | composition / audit |

## 📚 Example Library

<details><summary><strong>1 · Minimal — an inert SAML provider with secure defaults</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name = "corp-adfs"
  }
}
```

> 💡 The minimal call creates only the provider object — no metadata URL or certificate, so it is inert until wired to an IdP. `annotation` is preserved as `orchestrator:terraform`, and the strict signing/encryption defaults (`want_assertions_encrypted`, `want_assertions_signed`, `want_requests_signed`, `want_response_signed` all `true`) are already in place.
</details>

<details><summary><strong>2 · Wiring the IdP metadata endpoint</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name         = "corp-adfs"
    entity_id    = "https://apic.example.com/saml"
    metadata_url = "https://adfs.example.com/FederationMetadata/2007-06/FederationMetadata.xml"
  }
}
```

> ℹ️ `entity_id` is the service-provider identifier APIC presents to the IdP; `metadata_url` is the IdP's own metadata endpoint. Both are typically supplied by the identity team standing up the ADFS/Okta/Ping Identity trust.
</details>

<details><summary><strong>3 · Selecting the identity-provider type</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name = "corp-okta"
    id_p = "okta"
  }
}
```

> ℹ️ `id_p` must be one of `adfs`, `okta`, or `"ping identity"` — validated at plan time against the live provider schema.
</details>

<details><summary><strong>4 · Reaching the IdP through an HTTPS proxy</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name        = "corp-adfs"
    https_proxy = "https://proxy.example.com:8080"
  }
}
```

> ℹ️ Set `https_proxy` when APIC's out-of-band management network cannot reach the IdP's metadata URL directly.
</details>

<details><summary><strong>5 · A CA certificate for signed/encrypted SAML payloads</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name = "corp-adfs"
    tp   = file("${path.module}/certs/adfs-ca.pem")
  }
}
```

> 🔒 `tp` is the IdP's Certificate Authority certificate, used to validate signed/encrypted SAML assertions and responses. It is not itself a secret (it is a public certificate), but keep it under change control like any trust anchor.
</details>

<details><summary><strong>6 · Relaxing the signing posture (explicit opt-out)</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name                   = "legacy-idp"
    want_requests_signed   = false
    want_response_signed   = true
  }
}
```

> ⚠️ Every `want_*` flag defaults to `true` (signed requests/response, signed and encrypted assertions). Setting `want_requests_signed = false` is a deliberate widening — use it only where the IdP genuinely cannot validate signed auth requests, and keep the remaining flags at their strict default.
</details>

<details><summary><strong>7 · A non-default signature algorithm</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name    = "corp-adfs"
    sig_alg = "SIG_RSA_SHA384"
  }
}
```

> ℹ️ `sig_alg` must be one of the five `SIG_RSA_SHA*` variants; `SIG_RSA_SHA256` is the provider's own default and this module's default.
</details>

<details><summary><strong>8 · Enabling periodic IdP reachability monitoring</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name            = "corp-adfs"
    monitor_server  = "enabled"
    monitoring_user = "svc-saml-monitor"
    retries         = 3
    timeout         = 10
  }

  saml_provider_monitoring_password = var.saml_monitoring_password # a root-level sensitive variable
}
```

> 🔒 `saml_provider_monitoring_password` is a dedicated `sensitive = true` input, kept out of the `saml_provider` object. Pass it from a secrets manager or an ephemeral sensitive root variable — never a literal in version control.
</details>

<details><summary><strong>9 · The AAA provider database password</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider     = { name = "corp-adfs" }
  saml_provider_key = var.saml_provider_key # a root-level sensitive variable
}
```

> 🔒 `key` is credential-bearing and is deliberately not part of the typed `saml_provider` object — it is accepted only through the dedicated `saml_provider_key` sensitive variable so Terraform redacts it from plan/apply output.
</details>

<details><summary><strong>10 · A GUI login banner message</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name               = "corp-adfs"
    gui_banner_message = "Sign in with your corporate credentials"
  }
}
```

> ℹ️ `gui_banner_message` is shown on the APIC GUI login redirect banner — cosmetic only, no security posture.
</details>

<details><summary><strong>11 · Relations to fabric-access objects (by DN)</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name                                      = "corp-adfs"
    relation_to_provider_reachability_epp_dn  = "uni/tn-common/attentityarep-corp-reach-epp"
    relation_to_attachable_target_group_dn    = "uni/tn-common/attentitygrp-corp-atg"
  }
}
```

> ⚠️ Both relations are classic flat DN-string attributes — the referenced objects must exist (owned by their own fabric-access modules) or the provider's `validate_relation_dn` check fails the apply.
</details>

<details><summary><strong>12 · A single provider group</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = { name = "corp-adfs" }

  provider_groups = {
    "corp-adfs-group" = { name = "corp-adfs-group", description = "Selected by the corp-saml login domain" }
  }
}
```

> 💡 `provider_groups` is a map keyed by a stable natural key — here the group name itself — so adding a second group later never disturbs this one's address in state.
</details>

<details><summary><strong>13 · Multiple provider groups (e.g. staged rollout)</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = { name = "corp-adfs" }

  provider_groups = {
    "corp-adfs-pilot" = { name = "corp-adfs-pilot", description = "Pilot login domain" }
    "corp-adfs-prod"  = { name = "corp-adfs-prod", description = "Production login domain" }
  }
}
```

> ℹ️ Each map entry becomes its own `aci_saml_provider_group` resource via `for_each` — order-independent, and safe to add or remove entries without touching the others.
</details>

<details><summary><strong>14 · A fully-specified SAML provider (metadata + posture + monitoring + groups)</strong></summary>

```hcl
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name               = "corp-adfs"
    name_alias         = "Corporate ADFS"
    description        = "Primary corporate SAML IdP"
    entity_id          = "https://apic.example.com/saml"
    metadata_url       = "https://adfs.example.com/FederationMetadata/2007-06/FederationMetadata.xml"
    gui_banner_message = "Sign in with your corporate credentials"
    id_p               = "adfs"
    sig_alg            = "SIG_RSA_SHA256"
    monitor_server     = "enabled"
    monitoring_user    = "svc-saml-monitor"
    retries            = 3
    timeout            = 10
  }

  saml_provider_key                 = var.saml_provider_key
  saml_provider_monitoring_password = var.saml_monitoring_password

  provider_groups = {
    "corp-adfs-group" = { name = "corp-adfs-group" }
  }
}
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — SAML provider, provider group, and fabric-access relations</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) This module: the SAML IdP binding and the group a login domain will select.
module "saml" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-saml.git?ref=v1.0.0"

  saml_provider = {
    name         = "corp-adfs"
    entity_id    = "https://apic.example.com/saml"
    metadata_url = "https://adfs.example.com/FederationMetadata/2007-06/FederationMetadata.xml"
    tp           = file("${path.module}/certs/adfs-ca.pem")

    # Fabric-access objects referenced by DN; owned by their own modules, not
    # by this one. Fabric/AAA scope has no tenant → VRF → BD chain to compose
    # through, so these relations are the equivalent cross-module wiring here.
    relation_to_provider_reachability_epp_dn = "uni/tn-common/attentityarep-corp-reach-epp"
    relation_to_attachable_target_group_dn   = "uni/tn-common/attentitygrp-corp-atg"
  }

  saml_provider_key = var.saml_provider_key

  provider_groups = {
    "corp-adfs-group" = {
      name        = "corp-adfs-group"
      description = "Selected by the corp-saml login domain"
    }
  }
}

# 2) Downstream (external to this catalog): a login domain selects the group
#    by name to activate SAML authentication for APIC logins. Login-domain
#    management is not modeled in this catalog — shown here for context only.
output "saml_provider_dn" { value = module.saml.id }
output "saml_provider_group_dns" { value = module.saml.provider_group_dns }
```

> 🏗️ One SAML provider and its provider group out; a login domain (managed elsewhere) references the group by name to complete SAML federation. Unlike the tenant-scoped module chains in this catalog, this composition is fabric/AAA-scoped end to end — there is no parent tenant to wire through.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `saml_provider` | `object({...})` | ✅ | — | The SAML provider: name, IdP identity/metadata, signing posture, monitoring, metadata tail, and classic relations. |
| `saml_provider_key` | `string` | ➖ | `null` | Sensitive. AAA provider database password. |
| `saml_provider_monitoring_password` | `string` | ➖ | `null` | Sensitive. Password for periodic IdP reachability monitoring. |
| `provider_groups` | `map(object({...}))` | ➖ | `{}` | SAML provider groups, keyed by a stable natural key. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "saml_provider" {
  type = object({
    name                                      = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    entity_id                                 = optional(string, null)                    # SP entity identifier presented to the IdP
    metadata_url                              = optional(string, null)                    # IdP metadata endpoint URL
    https_proxy                               = optional(string, null)                    # HTTPS proxy to reach the IdP's metadata endpoint
    gui_banner_message                        = optional(string, null)                    # APIC GUI login redirect banner message
    id_p                                      = optional(string, "adfs")                  # adfs | okta | "ping identity"
    monitor_server                            = optional(string, "disabled")              # disabled | enabled
    monitoring_user                           = optional(string, "default")               # monitoring username
    retries                                   = optional(number, 1)                       # 1-5
    timeout                                   = optional(number, 5)                       # 5-60 (seconds)
    sig_alg                                   = optional(string, "SIG_RSA_SHA256")        # one of the five SIG_RSA_SHA* variants
    want_assertions_encrypted                 = optional(bool, true)                      # require encrypted assertions
    want_assertions_signed                    = optional(bool, true)                      # require signed assertions
    want_requests_signed                      = optional(bool, true)                      # sign outbound auth requests
    want_response_signed                      = optional(bool, true)                      # require signed SAML response
    tp                                         = optional(string, null)                    # IdP CA certificate (PEM)
    annotation                                = optional(string, "orchestrator:terraform") # ACI annotation marker
    name_alias                                = optional(string, null)                    # GUI display alias
    description                               = optional(string, null)                    # free-form description
    relation_to_provider_reachability_epp_dn  = optional(string, null)                    # DN of a Provider Reachability EPP (fvAREpP)
    relation_to_attachable_target_group_dn    = optional(string, null)                    # DN of an Attachable Target Group (fvATg)
  })
  # validations: name length/charset; id_p, monitor_server, sig_alg enums; retries/timeout ranges
}

variable "saml_provider_key" {
  type      = string
  default   = null
  sensitive = true
}

variable "saml_provider_monitoring_password" {
  type      = string
  default   = null
  sensitive = true
}

variable "provider_groups" {
  type = map(object({
    name        = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}
  # validations: name length/charset for every entry
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | SAML provider Distinguished Name (`uni/userext/samlext/samlprovider-{name}`) | Primary cross-module reference. |
| `name` | SAML provider name | For composition / audit. |
| `provider_group_dns` | Map of `provider_groups` key → provider group DN | For login-domain configuration / audit. |
| `provider_group_names` | Map of `provider_groups` key → provider group name | For composition / audit. |

No output ever carries `key` or `monitoring_password` — both remain write-only, sensitive inputs.

## 🧠 Architecture Notes

- **Two resources, one keystone, no DN nesting.** `aci_saml_provider.this` is the keystone; `aci_saml_provider_group.this` is iterated with `for_each` over `provider_groups`. Unlike most composites in this suite, the group's DN does **not** nest under the keystone's DN — both sit directly under `uni/userext/samlext`. They are modeled together because they are provisioned and reviewed as one unit when standing up SAML federation, not because of DN parentage.
- **Fabric-root scope.** Neither resource takes a `parent_dn` (or the deprecated `tenant_dn` pattern seen elsewhere in this provider); this module intentionally accepts no parent DN input.
- **Classic (SDKv2) shape throughout.** Both resources predate the plugin-framework migration in this provider line: enums are validated by the classic `expected X to be one of [...]` error, and the two relations (`relation_aaa_rs_prov_to_epp`, `relation_aaa_rs_sec_prov_to_epg`) are flat DN-string attributes rather than typed `relation_to_*` objects.
- **Secrets isolated from the typed object.** `key` and `monitoring_password` are modeled as dedicated `sensitive = true` variables outside `saml_provider`, because Terraform variable sensitivity applies at the variable level, not per nested object attribute — bundling them into the main object would either mark harmless fields sensitive too, or leave the secrets unprotected.
- **Numeric-as-string ergonomics.** `retries` and `timeout` are `number` in this module's interface (with plan-time range validation) and rendered to the provider's string form via `tostring()`; the four `want_*` posture flags are `bool` rendered to `"yes"`/`"no"`.
- **Secure by default.** The minimal call leaves the provider inert (no metadata URL or certificate) while preserving the provider's own strict signing/encryption defaults — nothing is silently loosened.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `saml_provider.want_assertions_encrypted` | `true` — IdP must encrypt assertions | Set `false` only for an IdP that cannot encrypt. |
| `saml_provider.want_assertions_signed` | `true` — assertions inside the response must be signed | Set `false` only where the IdP cannot sign assertions. |
| `saml_provider.want_requests_signed` | `true` — outbound auth requests are signed | Set `false` only where the IdP cannot validate signed requests. |
| `saml_provider.want_response_signed` | `true` — the SAML response message must be signed | Set `false` only where the IdP cannot sign responses. |
| `saml_provider.sig_alg` | `SIG_RSA_SHA256` | Set a stronger (`SIG_RSA_SHA384`/`SIG_RSA_SHA512`) or IdP-required variant explicitly. |
| `saml_provider.monitor_server` | `disabled` | Set `"enabled"` with `monitoring_user` / `saml_provider_monitoring_password` to enable reachability checks. |
| `saml_provider.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| `saml_provider_key` / `saml_provider_monitoring_password` | `null` — unmanaged, never in the typed object or outputs | Set explicitly from a secrets manager or sensitive root variable. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `saml_provider` and `provider_groups` object types, runs the name/enum/range validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of the two classic relations (server-side `validate_relation_dn`), APIC-side name-collision checks, actual IdP metadata retrieval/trust validation, and the computed DNs returned as `id` / `provider_group_dns`.

## 💬 Example Output

```text
$ terraform output
id                   = "uni/userext/samlext/samlprovider-corp-adfs"
name                 = "corp-adfs"
provider_group_dns   = {
  "corp-adfs-group" = "uni/userext/samlext/samlprovidergroup-corp-adfs-group"
}
provider_group_names = {
  "corp-adfs-group" = "corp-adfs-group"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `saml_provider.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `saml_provider.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `saml_provider.id_p must be one of: adfs, okta, "ping identity"` | Unsupported IdP type | Use one of the three supported values. |
| `saml_provider.retries must be between 1 and 5` / `timeout must be between 5 and 60` | Value outside the provider's supported range | Adjust to the documented range. |
| Changing `saml_provider.name` wants to destroy/recreate the provider | `name` is immutable (force-new) | Treat a rename as a migration. |
| Apply fails validating a classic relation | `relation_to_provider_reachability_epp_dn` / `relation_to_attachable_target_group_dn` targets a DN that does not exist | Create the referenced fabric-access object first (or in the same apply); do not disable `validate_relation_dn`. |
| Users can't log in via SAML even though `terraform apply` succeeded | No login domain has selected the provider group yet | Complete the login-domain configuration (outside this module's scope) referencing `provider_group_names` / `provider_group_dns`. |
| `Post ... 401` / authentication error (for the caller's own APIC session) | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_saml_provider`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/saml_provider)
- Cisco ACI provider — [`aci_saml_provider_group`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/saml_provider_group)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `aaaSamlProvider` (SAML provider) and `aaaSamlProviderGroup` (provider group).
- Sibling modules: `terraform-aci-attachable-access-entity-profile`, other fabric-access modules that own the objects referenced by DN in the classic relations.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
