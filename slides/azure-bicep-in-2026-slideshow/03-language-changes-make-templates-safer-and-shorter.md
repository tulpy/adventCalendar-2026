---
layout: default
background: prism
---

<BrandBadge text="INSIGHT AI" />

# What changed in Bicep templates

<div class="deck-table deck-table--language">

| Change | Release | Where it helps |
| --- | --- | --- |
| Multiline string interpolation (GA) | Jan · [v0.40.2](https://github.com/Azure/bicep/releases/tag/v0.40.2) | Keep readable template strings without manual concatenation. |
| `roleDefinitions()` | Apr · [v0.42.1](https://github.com/Azure/bicep/releases/tag/v0.42.1) | Look up a built-in role by name instead of embedding its GUID. |
| `.bicepparam` inheritance (GA) | Jun · [v0.44.1](https://github.com/Azure/bicep/releases/tag/v0.44.1) | Share a base parameter file and override environment values using `extends`. |
| `@nullIfNotFound()` and `this` helpers (GA) | Jun · [v0.44.1](https://github.com/Azure/bicep/releases/tag/v0.44.1) | Handle a missing existing resource explicitly instead of assuming it exists. |

</div>

<!--
October v0.48.1 notes that the nullable-existing and this-namespace features now emit the GA
template language version. Pin and test the version used to compile and deploy your pilot.
-->
