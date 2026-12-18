---
layout: default
background: prism
---

<BrandBadge text="INSIGHT AI" />

# Start with CI, then pilot on one module

<div class="deck-steps">
  <ActionStep :number="1" title="Pin the CLI and share a lint policy" color="var(--insight-heart)">
    Use the same tested Bicep version locally and in CI. Build with explicit config and gate pull requests on agreed rules.
  </ActionStep>
  <ActionStep :number="2" title="Add a snapshot check" color="var(--insight-heart)">
    Capture a baseline for one parameter file. Review expected-resource changes alongside the pull request.
  </ActionStep>
  <ActionStep :number="3" title="Pilot parameter inheritance and generated docs" color="var(--insight-heart)">
    Try both in one shared module. Compare review effort and diagnose unexpected changes before rolling out.
  </ActionStep>
</div>
