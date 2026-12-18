---
layout: default
background: prism
---

<BrandBadge text="INSIGHT AI" />

# Catch more before deployment

<div class="deck-grid">
  <div class="insight-card deck-panel">
    <h2>February · Snapshot (GA)</h2>
    <p>Capture and compare expected resources from a parameter file without deploying.</p>
  </div>
  <div class="insight-card deck-panel">
    <h2>September · Shared config</h2>
    <p>Use <code>extends</code> in <code>bicepconfig.json</code> to share team-wide linter rules.</p>
  </div>
  <div class="insight-card deck-panel">
    <h2>November · Explicit CI config</h2>
    <p>Pass <code>--config</code> to use a known policy for the whole build, including local modules.</p>
  </div>
  <div class="insight-card deck-panel">
    <h2>December · Secure module inputs</h2>
    <p>Lint detects both plain values sent to secure inputs and secrets sent to non-secure inputs.</p>
  </div>
</div>

<p class="deck-sources">
  Release notes:
  <a href="https://github.com/Azure/bicep/releases/tag/v0.41.2">v0.41.2</a> ·
  <a href="https://github.com/Azure/bicep/releases/tag/v0.47.16">v0.47.16</a> ·
  <a href="https://github.com/Azure/bicep/releases/tag/v0.49.2">v0.49.2</a> ·
  <a href="https://github.com/Azure/bicep/releases/tag/v0.50.24">v0.50.24</a>
</p>

<!--
Try bicep snapshot main.bicepparam to capture a baseline, then
bicep snapshot main.bicepparam --mode validate to compare against it.
A local snapshot is not an Azure what-if against live resource state.
-->
