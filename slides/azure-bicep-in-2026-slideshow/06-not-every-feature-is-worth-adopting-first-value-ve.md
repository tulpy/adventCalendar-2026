---
layout: default
background: prism
---

<BrandBadge text="INSIGHT AI" />

# Deployment and registries: what to pilot

<div class="deck-table deck-table--adoption">

| Change | Status at the cutoff | Suggested use |
| --- | --- | --- |
| `@retryOn` | **GA** · [July v0.45.6](https://github.com/Azure/bicep/releases/tag/v0.45.6) | Retry selected transient error codes, not configuration errors. |
| Non-ACR OCI registries | **Experimental** · [July v0.45.6](https://github.com/Azure/bicep/releases/tag/v0.45.6) | Test publishing and restoring from a registry such as GHCR in a sandbox. |
| Runtime values in tags and SKU | **Experimental** · [July v0.46.1](https://github.com/Azure/bicep/releases/tag/v0.46.1) | Test preserving existing values during redeployment. |
| `oci:` / `file:` artifact schemes and conditional type narrowing | **Experimental** · [Dec v0.50.24](https://github.com/Azure/bicep/releases/tag/v0.50.24) | Trial separately; avoid making either a production prerequisite. |

</div>

<!--
Retry was initially announced as GA in May v0.43.1. In v0.43.8 the flag was restored
because template language version 2.0 did not yet support it. July v0.45.6 marks the
return to GA. The July non-ACR OCI option and December artifact schemes are distinct
experimental additions with different flags.
-->
