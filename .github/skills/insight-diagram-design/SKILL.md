---
name: insight-diagram-design
description: "Draw, refine, and redraw diagrams (architecture, flowchart, sequence, deployment, data flow and 30 more types) in Insight styling or a requested project theme, with editable SVG and matching HTML/PNG previews when the project convention calls for them."
---

# Insight Diagram Design

An Insight-skinned build of Cathryn Lavery's `diagram-design` editorial system (MIT, https://github.com/cathrynlavery/diagram-design, tracked to upstream v2.6.33). The design rules are the upstream rules; Insight's official palette and typography are the default profile, so there is no first-run style gate or onboarding step. Never reintroduce the upstream defaults (white-smoke paper, jet-black ink, atomic-tangerine accent).

Insight is the default design profile. When a user explicitly asks to continue an existing diagram collection's style, follow that collection's established palette, typography, backgrounds, and visual conventions for the requested deliverables; do not mix the project theme with Insight tokens. This scoped style override does not change the default for standalone diagrams.

This file is self-contained for the core system and the architecture type, and the skill ships the current color Microsoft Azure architecture icons in `assets/azure-icons/` (see section 4, Azure service icons). For any of the other 40 visual types, clone the upstream repository and read `skills/diagram-design/references/type-<name>.md` before drawing, applying the tokens in section 4 of this file in place of every hex value the reference mentions:

```bash
git clone --depth 1 https://github.com/cathrynlavery/diagram-design /tmp/diagram-design
ls /tmp/diagram-design/skills/diagram-design/references/
```

Upstream also carries reference families this file does not restate. They work with the Insight skin unchanged, because they are behavioural rather than chromatic -- substitute the section 4 tokens wherever they name a colour:

| Reference | What it is for |
|---|---|
| `semantic-patterns.md` | Choosing by what the system *does* rather than by how the information is arranged |
| `primitive-annotation.md` | The italic-serif editorial callout |
| `primitive-sketchy.md` | A hand-drawn displacement filter over any variant |
| `primitive-terminal.md` | Wrapping a diagram in CLI chrome |
| `profiles.md` | Serving several clients from one install without editing the style guide |
| `doctor.md` | First-run diagnostics and health checks |

Newer upstream types not covered by that table include heatmap, streamgraph (a Line variant) and marimekko (a Treemap variant).

---

## 1. Philosophy

The highest-quality move is usually deletion. Every node represents a distinct idea; two nodes that always travel together are one node. Every connection carries information; if the relationship is obvious from layout, remove the line. The accent is editorial, not a flag: one or two focal nodes per diagram. The diagram is done when nothing can be removed.

Target density 4 out of 10. Above 9 nodes it is probably two diagrams, unless it is a faithful redraw of an existing figure (section 10), which may zone up to 24.

## 2. When to use

Use when a reader will learn more from a visual than from prose, a table or a list. Do not use for lists (table or bullets), simple before/after (table), or a one-shape diagram (write the sentence).

### Customer and private data

Keep reusable skill content free of customer-specific information. Do not copy customer names, people or contact details, tenant, subscription or account identifiers, domains, IP addresses, credentials, internal hostnames, or proprietary configurations and topologies into this file, bundled references, assets, examples, screenshots, image metadata, or packaged skill bundles. Use clearly synthetic values such as `Region A`, `Example tenant`, and `example.invalid` in reusable examples, and label them illustrative. When creating a customer deliverable, include only information the user authorized and needs; do not persist it in reusable skill files or examples.

## 3. Selecting a type

Choose one visual type by the dominant axis. The full guide with 41 types lives upstream; the ones that come up most in Insight work:

| Showing | Type | Upstream reference |
|---|---|---|
| Components and connections in a system, Azure or otherwise | Architecture | built in below |
| Where software runs: zones, hosts, replicas, ports | Deployment | type-deployment.md |
| Decision logic with branches | Flowchart | type-flowchart.md |
| Time-ordered messages between actors | Sequence | type-sequence.md |
| Cross-functional process with handoffs | Swimlane | type-swimlane.md |
| Multi-actor sequential process with data handoffs | Process | type-process.md |
| Role-scoped data flow through a pipeline | Data flow | type-data-flow.md |
| Sources to core to consumers of a data platform | DP integration | type-dp-integration.md |
| Bronze, silver, gold data tiers | Medallion | type-medallion.md |
| Stacked abstraction or control levels | Layer stack | type-layers.md |
| Legacy IT landscape, the before state in a modernisation proposal | IT current-state | type-it-state.md |
| Two-axis prioritisation | Quadrant | type-quadrant.md |
| Events in time, or tasks and phases | Timeline, Gantt | type-timeline.md, type-gantt.md |
| Entities, fields and relationships | ER, Database schema | type-er.md, type-db-schema.md |

Before drawing a new diagram, state the plan in one short message: type, size preset, and anything the budget will force out. For a narrow edit to an existing diagram, implement the requested refinement without a planning pause unless it changes the diagram's type, scope, size, or output contract, or requires a material design decision.

## 4. Insight design system

All colours are referred to by semantic role. Sources: Insight brand guide (Hustle, Inspired, Harmony, Hunger, Heart, Vision, Zeal, Carbon, Cloud, Calm, Clarity) and the Brandfetch profile for insight.com (Shiraz #AE0A46, Taupe #3E332D, Mine Shaft #222222, White). The Insight document theme confirms the same set: accent1 #ED1944, accent2 #D30E8C, accent3 #B01C87, accent4 #582873, accent5 #4F93D9, accent6 #57B5E6.

### Semantic roles

| Role | Purpose | Light (documents, default) | Dark (dark slides) |
|---|---|---|---|
| `paper` | Page background, node mask fill | `#FFFFFF` white | `#222222` Mine Shaft |
| `paper-2` | Framed container background, secondary fill | `#F5F5F5` Clarity | `#2E2825` |
| `ink` | Primary text and stroke | `#3E332D` Carbon | `#F5F5F5` Clarity |
| `muted` | Secondary text, default arrow stroke | `#6B625C` Carbon at 70 per cent | `#BDBDBD` Cloud |
| `soft` | Sublabels, boundary labels | `#8F8781` | `#9A9490` |
| `rule` | Hairline borders | `rgba(62,51,45,0.12)` | `rgba(245,245,245,0.12)` |
| `rule-solid` | Stronger borders, baselines | `#BDBDBD` Cloud | `rgba(189,189,189,0.30)` |
| `accent` | Focal elements, one or two per diagram | `#D40E8C` Harmony | `#E94FB0` Harmony lifted |
| `accent-tint` | Fill for accent-bordered boxes | `rgba(212,14,140,0.08)` | `rgba(233,79,176,0.12)` |
| `link` | HTTP and API calls, external systems | `#5990F0` Vision | `#4EC7EA` Zeal |

Rules that follow from the brand:

- Harmony is the one accent. Never use Hustle, Inspired or Hunger as a second accent in the same diagram; if the brand gradient is wanted, it belongs on the page chrome (heading rule, cover band), never inside the SVG.
- Vision blue is reserved for `link` arrows and external-call markers. It is also the AI Apps & Data practice colour, which is a happy coincidence, not a licence to use it on nodes.
- Carbon is the ink for documents and print. On a dark slide, invert per the dark column; do not put Carbon on a dark background.
- Paper is pure white on the light skin because Insight diagrams are placed inside white Word documents and PDFs. The framed variant uses Clarity `#F5F5F5` as `paper-2`. Exported PNGs have a transparent background, so the white masks disappear into any white page.
- No rainbow: the seven brand colours do not all appear in one diagram. Three roles carry a diagram: paper, ink, accent. Everything else is a muted variant.

### Series palette (multi-series chart types only, radar and line)

The focal series takes `accent`. Non-focal series, in order: `series-1` Heart `#582873`, `series-2` Vision `#5990F0`, `series-3` Zeal `#4EC7EA`, `series-4` Hunger `#B01C87`, `series-5` Cloud `#BDBDBD`. Fills at 0.18 opacity, strokes full colour. Never backfill these onto architecture, swimlane or process diagrams.

### Node type to treatment

| Type | Fill | Stroke |
|---|---|---|
| `focal` (1 or 2 max) | `accent-tint` | `accent` |
| `backend`, API, step | `#FFFFFF` | `ink` |
| `store`, state | `ink @ 0.05` | `muted` |
| `external`, cloud, third party | `ink @ 0.03` | `ink @ 0.30` |
| `input`, user | `muted @ 0.10` | `soft` |
| `optional`, async | `ink @ 0.02` | `ink @ 0.20`, dashed `4,3` |
| `security`, trust boundary | `accent @ 0.05` | `accent @ 0.50`, dashed `4,4` |
| `retired`, removed or under review | `paper` | `soft @ 0.60`, dashed `2,3`, text in `soft` |

The `retired` treatment is an Insight addition for provisioning and migration documents where a component is drawn greyed to show it has been removed or is pending a decision. It never takes a tag box.

### Azure service icons (mandatory on Azure diagrams)

Every node that stands for an Azure service or resource carries the official Microsoft Azure architecture icon. This is not optional and not a style choice: an Azure diagram without the official icons is incomplete. Nodes that are not Azure services (people, browsers, third-party SaaS, on-premises systems, code modules, generic concepts) carry no icon. Never substitute a generic glyph, an emoji, a hand-drawn shape or a recoloured icon, and never place an icon on a non-Azure node to make the row look even.

Source of icons, in order:

1. `assets/azure-icons/<slug>.svg` next to this file. The full current color SVG collection mirrored by [AZ Icons](https://az-icons.com/), copied unmodified from the Microsoft Azure Public Service Icons pack; `assets/azure-icons/index.json` maps each slug to the official file name. Look there first, and match by service rather than by product nickname (Cognitive Search is `ai-search`, Form Recognizer is `document-intelligence`, AI Studio is `ai-foundry`).
2. For a service that is not bundled, download the current official pack from https://learn.microsoft.com/azure/architecture/icons/ and copy the icon file unmodified. Microsoft Entra ID icons ship in the separate Entra set linked from https://learn.microsoft.com/entra/architecture/architecture-icons .
3. If no official icon exists, draw the node without one and say so in the fidelity ledger. Do not approximate.

Embedding: the output is single-file, so inline the icon as a nested `<svg>` inside the node, never as an external `<image href>`. Keep the icon's own `viewBox` (almost always `0 0 18 18`), gradients and colours; strip only the outer `<svg>` wrapper attributes and the `<title>`, and add `aria-hidden="true"`. When the same icon appears more than once on a page (two storage accounts, three container apps), prefix its internal `id` values and the matching `url(#...)` references per instance, because the pack's gradients carry fixed ids that would otherwise collide. The node's `<title>` and `<desc>` on the page carry the accessible name.

Geometry of the icon node, standard ramp: height 96, width 120 or wider, tag box at the top-left as usual, icon 24 by 24 centred horizontally with its top at `y+16`, name baseline at `y+62`, sublabel baseline at `y+78`. Presentation ramp: height 112, icon 32, name at `y+72`, sublabel at `y+92`. A diagram mixes icon nodes and plain nodes only when some nodes are not Azure services; all nodes in one row share the same height regardless.

```svg
<rect x="X" y="Y" width="120" height="96" rx="6" fill="#FFFFFF"/>
<rect x="X" y="Y" width="120" height="96" rx="6" fill="FILL" stroke="STROKE" stroke-width="1"/>
<rect x="X+8" y="Y+6" width="28" height="12" rx="2" fill="transparent" stroke="STROKE@0.40" stroke-width="0.8"/>
<text x="X+22" y="Y+15" ... letter-spacing="0.08em">PAAS</text>
<svg x="CX-12" y="Y+16" width="24" height="24" viewBox="0 0 18 18" aria-hidden="true"><!-- icon markup, unmodified --></svg>
<text x="CX" y="Y+62" fill="#3E332D" font-size="12" font-weight="600" font-family="'Inter', Arial, sans-serif" text-anchor="middle">Azure Function</text>
<text x="CX" y="Y+78" fill="#6B625C" font-size="9" font-family="'Geist Mono', monospace" text-anchor="middle">blob trigger</text>
```

Terms: Microsoft permits the icons in architecture diagrams, training material and documentation about Azure. They must not be altered, recoloured, cropped or used as a product or company logo; the pack's `Microsoft_Terms_of_Use.pdf` governs.

### Typography

Insight's brand faces are Greycliff CF (all headings and body) and Klinic Slab (headlines and special situations only). Both are commercial, so diagrams use the theme's public substitutes, with Arial as the system fallback, matching Insight documents.

| Role | Family | Size | Weight | Usage |
|---|---|---|---|---|
| `title` | Inter (Greycliff CF stand-in) | 28px | 600, tracked -0.02em | Page H1 only |
| `node-name` | Inter | 12px | 600 | Human-readable labels |
| `sublabel` | Geist Mono | 9px | 400 | Ports, protocols, SKUs, URLs |
| `eyebrow`, tag | Geist Mono | 8px | 500, uppercase, tracked 0.14em | Type tags, zone labels, axis labels |
| `arrow-label` | Geist Mono | 8px | 400, tracked 0.06em | Arrow annotations, all caps, 14 characters or fewer |
| `callout` | Roboto Slab italic (Klinic Slab stand-in) | 14px | 400 | Editorial asides only, two per diagram at most |

```html
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=Geist+Mono:wght@400;500;600&family=Roboto+Slab:wght@400&display=swap" rel="stylesheet">
```

Font stacks: sans `'Inter', 'Greycliff CF', Arial, sans-serif`; mono `'Geist Mono', ui-monospace, monospace`; slab `'Roboto Slab', 'Klinic Slab', Georgia, serif`. Mono is for technical content only. Never JetBrains Mono, never Verdana.

Type ramp by size class: standard (doc presets) title 28, node 12, sublabel 9, arrow 8, box min height 48, min gap 24; presentation (slide and social presets) title 40, node 16, sublabel 12, arrow 12, box min height 64, min gap 40; print presets use the standard ramp with title 32.

### Stroke, radius, spacing

`stroke-thin` 0.8 for tag boxes and leaf nodes, `stroke-default` 1, `stroke-strong` 1.2 for emphasis and primary flow. Radius 4 for tags, 6 for node boxes, 8 for containers. Every coordinate, size, gap and font size is divisible by 4; stroke widths and opacities are exempt.

## 5. Universal anti-patterns

Dark mode with cyan or purple glow; identical boxes for every node; a legend floating inside the diagram area; arrow labels without a mask rect; vertical `writing-mode` text; three equal-width summary cards; any shadow on any element; radius above 10px; the accent on every important node; reproducing a Mermaid or draw.io renderer's layout instead of an editorial one; any breach of the eight connector rules in section 6; the brand gradient inside the SVG; more than one brand colour on nodes; an Azure service drawn without its official icon, or an icon that is recoloured, generic or invented.

## 6. Core SVG primitives

### Background

Default is clean paper: a single `<rect width="100%" height="100%" fill="#FFFFFF"/>`. No dot pattern, no secondary container. Use the framed variant (`paper-2` background, 1px `rule` border, 8px radius, 1.5rem padding) only for card-heavy pages.

### Arrow markers (define all three, always)

```svg
<marker id="arrow" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0, 8 3, 0 6" fill="#6B625C"/></marker>
<marker id="arrow-accent" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0, 8 3, 0 6" fill="#D40E8C"/></marker>
<marker id="arrow-link" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0, 8 3, 0 6" fill="#5990F0"/></marker>
```

Default arrows are `muted`; accent arrows mark the primary or headline flow; link arrows mark HTTP and API calls to external systems; dashed `5,4` on any colour means optional, passive, return or async. Draw arrows before boxes so lines sit behind nodes. Z-order is background, zones, arrows, nodes, legend.

### The eight connector rules (non-negotiable)

1. Rounded right-angle connectors are mandatory between nodes that do not share an x or y axis. Every bend is a quarter arc with `r=8` (`r=6` minimum in tight layouts). A plain straight `<line>` is allowed only when the endpoints share an axis **and** rule 7 is satisfied; sharing an axis is necessary for a straight line, never sufficient. A diagonal is an automatic fail.
2. Label-to-connector margin of 6 to 10px, always. The label sits above the line (or beside a vertical segment) on an opaque `paper` mask rect, and the mask never touches the stroke.
3. No overlapping connectors. Two connectors never share a stroke path or run on top of each other. Where two orthogonal arrows must cross, put a hop on the less important one. Parallel runs stay 12px or more apart along their whole length.
4. Shared edge, fanned attach points. N connectors on an edge of length L attach at `L * k / (N + 1)` from the leading corner, at least 12px apart, each routed orthogonally from its own point.
5. A connector does not pass behind a box that is not its source or destination. Reroute by default. If a cross-cutting bar is geometrically unavoidable, the stroke is dashed `4,3`, the label sits at the visible end, and no arrowhead lands on the intervening box.
6. A label mask does not overlap a node drawn after it, because the node fill would clip the text. Place labels on segments that run through open canvas; clearing a zone container is fine since zones are painted first.
7. The port must match the approach direction. A connector travelling mainly vertically leaves and enters through top and bottom ports; one travelling mainly horizontally uses side ports. An arrow reaching a side port on a vertical path reads as puncturing the node face rather than arriving from above or below. This bites hardest between two shapes whose side points share an x -- two diamonds on one centre line, say -- because rule 1 would license a straight line and that line then runs down tangent to both outlines, grazing them instead of connecting them. Elbow out into open canvas, descend, and come back in horizontally.
8. Every connector starts and ends on something. Both endpoints are a node edge, a node vertex or a junction dot, at that element's real coordinates -- not near them. A path that stops in open canvas is a dangling arrow; one that stops a few pixels short of its junction leaves a visible gap. This is the rule that refactoring breaks: merging two nodes into one, or moving a row, orphans the connector that used to join them and leaves an arrow pointing at nothing. After any layout change, re-derive every endpoint from the node geometry rather than trusting a coordinate that used to be right.

### Elbow paths (architecture grammar)

```svg
<!-- right then down, from (x1,y1) to (x2,y2), mid = (x1+x2)/2 -->
<path d="M x1,y1 H mid-8 Q mid,y1 mid,y1+8 V y2-8 Q mid,y2 mid+8,y2 H x2" fill="none" stroke="#6B625C" stroke-width="1.2" marker-end="url(#arrow)"/>
<!-- single bend, entering a node from below (destination above the source) -->
<path d="M x1,y_src H x2-8 Q x2,y_src x2,y_src-8 V y_dst" fill="none" stroke="#6B625C" stroke-width="1.2" marker-end="url(#arrow)"/>
<!-- hop on a horizontal line over a vertical crossing at cx -->
<path d="M x1,y H cx-8 a 8,8 0 0,1 16,0 H x2" fill="none" stroke="#6B625C" stroke-width="1" marker-end="url(#arrow)"/>
```

Use top and bottom ports for connectors that travel mainly vertically and side ports for mainly horizontal ones; an arrow entering a side on a vertical path looks like it punctures the node. Dashed paths follow the same routing grammar; the dash pattern only signals weight.

### Node box

```svg
<rect x="X" y="Y" width="W" height="H" rx="6" fill="#FFFFFF"/>                                <!-- 1 opaque paper mask -->
<rect x="X" y="Y" width="W" height="H" rx="6" fill="FILL" stroke="STROKE" stroke-width="1"/>  <!-- 2 styled box -->
<rect x="X+8" y="Y+6" width="28" height="12" rx="2" fill="transparent" stroke="STROKE@0.40" stroke-width="0.8"/>  <!-- 3 rectangular type tag -->
<text x="X+22" y="Y+15" fill="STROKE@0.8" font-size="7" font-family="'Geist Mono', monospace" text-anchor="middle" letter-spacing="0.08em">API</text>
<text x="CX" y="CY+2" fill="#3E332D" font-size="12" font-weight="600" font-family="'Inter', Arial, sans-serif" text-anchor="middle">Node Name</text>
<text x="CX" y="CY+18" fill="#6B625C" font-size="9" font-family="'Geist Mono', monospace" text-anchor="middle">sku or port</text>
```

### Arrow labels

```svg
<rect x="MID_X-18" y="ARROW_Y-20" width="36" height="12" rx="2" fill="#FFFFFF"/>
<text x="MID_X" y="ARROW_Y-11" fill="#8F8781" font-size="8" font-family="'Geist Mono', monospace" text-anchor="middle" letter-spacing="0.06em">WRITE</text>
```

Fourteen characters or fewer, all caps, centred on the segment midpoint, mask 14px above the stroke (8px text plus 6px gap).

Sibling branches are labelled alike. Where one decision fans out to several destinations, every one of those labels takes the same treatment relative to its own connector: all centred above their horizontal runs, or all beside their vertical runs on the same side at the same offset. Mixed placement across siblings -- one centred on its line, one hugging the right of its descent, one floating far from the line it belongs to -- reads as three unrelated annotations rather than one set of choices, and it is the reader, not the renderer, that notices.

### Zones

Group two or more nodes that share a tier or trust boundary, drawn before arrows and nodes. Maximum three zones; more reads as a swimlane.

```svg
<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="rgba(62,51,45,0.02)" stroke="rgba(62,51,45,0.10)" stroke-width="0.8"/>
<rect x="{label_x}" y="{y+4}" width="{label_w}" height="12" rx="2" fill="#FFFFFF"/>
<text x="{label_cx}" y="{y+13}" fill="rgba(62,51,45,0.40)" font-size="7" font-family="'Geist Mono', monospace" text-anchor="middle" letter-spacing="0.14em">AKS CLUSTER</text>
```

Leave 16px or more between the zone label and the first enclosed node (zone `y` = node top minus 32). Zones are painted before arrows, so a connector that crosses the zone's top edge will run over the label text: put the label at whichever end of the top edge no connector crosses (the label position is free, it does not have to be top-left). A trust boundary that matters semantically (private network, tenant edge) uses the `security` treatment instead of the zone wash.

### Legend

A horizontal strip below all nodes, never inside the diagram area: hairline in `rule`, the word LEGEND in `muted` Geist Mono 8px tracked 0.14em, items about 160px apart. Expand the `viewBox` height by 60px for it. The legend covers every treatment used and nothing else.

## 7. Layout, spacing and budget

Size presets set the `viewBox`: `doc-inline` 960 by 600 (default, body-width figure in a document), `doc-wide` 1280 by 720 (full-width document or wiki figure), `slide-16x9` 1280 by 720 with the presentation ramp, `slide-4x3` 1024 by 768, `social-og` 1200 by 632, `social-square` 1080 by 1080, `print-a4-landscape` 1120 by 792, `fit` from content plus 40px margins and 60px legend strip. Keep a 40px outer margin on every preset.

Allowed values on the 4px grid: font sizes 8, 12, 16, 20, 24, 28, 32, 40; node widths and heights 80, 96, 112, 120, 128, 140, 144, 160, 180, 200, 240, 320 (icon nodes are 96 high on the standard ramp, 112 on the presentation ramp); gaps 20, 24, 32, 40, 48; padding 8, 12, 16; radius 4, 6, 8.

Budget per diagram: 9 nodes, 12 arrows, 2 accent elements, 3 zones, 2 callouts; sequence 5 lifelines; swimlane 5 lanes; ER 8 entities; layers 6; tree depth 4; radar 5 axes and 5 series; bar 8 bars; Gantt 12 tasks; deployment 3 zones, 6 nodes, 8 paths. Over budget means overview plus detail, not a denser drawing.

Page layout for the HTML: eyebrow (Geist Mono) in `muted`, title (Inter 600), optional subtitle, then the diagram directly on the paper, then optional summary cards with varied widths (for example `1.1fr 1fr 0.9fr`, white background, 1px `rule` border, 6px radius, no shadow), then a colophon footer in Geist Mono with a hairline top border.

## 8. Pre-output checklist

Type fit: right type for the axis; plan stated or assumptions noted; a table would not do the same job. Remove test: can any node, arrow or label go; can any two nodes merge. Signal: accent on two elements or fewer; legend complete and nothing extra; within budget; one brand colour on nodes, Vision only on links. Technical: `<svg>` has `role="img"` and `aria-labelledby` pointing at a `<title>` that is the first child and a `<desc>` in plain content terms, both with IDs prefixed by the diagram slug; arrows drawn before boxes; every off-axis connector is an `r=8` elbow; every label has a masked 6 to 10px gap; no overlapping or shared-point connectors; nothing passes behind a non-endpoint box; no mask overlaps a later node; **every connector's two endpoints resolve to a real node edge, vertex or junction dot, re-derived from the node geometry rather than inherited from an earlier layout**; **every connector enters through the port its approach direction implies**; **sibling branch labels share one placement treatment**; legend in the bottom strip; every coordinate divisible by 4. Typography: names in Inter, technical text in Geist Mono, callouts in Roboto Slab italic, no JetBrains Mono, no Verdana. Icons: every Azure service node carries its official icon inlined and unmodified; no icon on nodes that are not Azure services; any Azure service with no official icon is named in the ledger.

Privacy: inspect visible text and embedded text or metadata in every output companion; confirm bundled examples use synthetic data and contain no customer-specific identifiers or topology.

From an upstream checkout, `python3 skills/diagram-design/scripts/self_check.py <file.html>` verifies the accessible-SVG contract and single-file safety, and `python3 scripts/verify-geometry.py <file.html>` checks label masks against nodes. Run both when available.

**Then render it and look at it.** The scripts are narrow: `self_check.py` covers the accessible-SVG contract and single-file safety, `verify-geometry.py` covers label masks against node rects. Neither one sees a connector that stops in open canvas, an arrow that enters the wrong port, a path that lands a few pixels short of its junction, or labels placed inconsistently across sibling branches. Every one of those passes both scripts cleanly and is obvious the moment a human looks at the picture. A diagram that has only been linted has not been checked.

Serve the file over HTTP (a `file://` URL is blocked in most headless browsers) and screenshot it:

```sh
python3 -m http.server 8931 --directory <dir> &   # note the PID; kill that PID when done
```

## 9. Output and export

Choose the output contract in this order:

1. Follow the user's explicitly requested formats and filenames.
2. When working in an existing project, preserve the established diagram file set, folder, and naming convention. If a related diagram already has editable `.svg`, HTML preview, and `.png` preview siblings, keep that set synchronized for the requested diagram too unless the user asks for a different output set.
3. For a new standalone diagram with no project convention, produce one self-contained `.html`: embedded CSS, inline SVG, no external assets beyond the Google Fonts stylesheet, and no script unless motion was requested.

When a project uses companion files, treat its established editable source as authoritative; when that source is SVG, regenerate the other outputs from it. Keep the HTML title, visible heading, SVG title/description, image alt text, and PNG render consistent with the approved title and content. Regenerate only the requested diagram's companions; do not rename, delete, or rewrite its references or unrelated examples. A lightweight HTML preview may load its sibling SVG when that is the established project pattern; the self-contained HTML rule applies to standalone output.

### Publish accepted SVGs to the wiki

For this `azure-networking-uplift` repository, acceptance includes publishing every created or updated SVG to the wiki media folder.

1. Treat the requested SVG as the authoritative source and complete its visual validation first.
2. Resolve the repository root and copy the SVG to `docs/wiki/.media/`, preserving its filename.
3. Replace an existing destination file when the source is an accepted update.
4. Skip the copy when the authoritative SVG is already in `docs/wiki/.media/`.
5. Verify that the published file is byte-for-byte identical to the authoritative SVG.
6. Keep HTML and PNG companions in their established locations, and copy them to the wiki only when explicitly requested.

Use the template below as the page shell for standalone HTML.

```html
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>[Diagram title]</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=Geist+Mono:wght@400;500;600&family=Roboto+Slab:wght@400&display=swap" rel="stylesheet">
<style>
  *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
  :root { --paper:#FFFFFF; --paper-2:#F5F5F5; --ink:#3E332D; --muted:#6B625C; --soft:#8F8781; --accent:#D40E8C; --link:#5990F0;
          --sans:'Inter','Greycliff CF',Arial,sans-serif; --mono:'Geist Mono',ui-monospace,monospace; --slab:'Roboto Slab','Klinic Slab',Georgia,serif; }
  body { font-family:var(--sans); background:var(--paper); color:var(--ink); min-height:100vh; display:flex; align-items:center; justify-content:center; padding:3rem 2rem; }
  .frame { max-width:1200px; width:100%; }
  .eyebrow { font-family:var(--mono); font-size:0.66rem; font-weight:500; letter-spacing:0.18em; text-transform:uppercase; color:var(--muted); margin-bottom:0.5rem; }
  h1 { font-family:var(--sans); font-size:clamp(1.5rem,2.4vw + 0.75rem,1.75rem); font-weight:600; letter-spacing:-0.02em; line-height:1.15; margin-bottom:1.5rem; }
  svg { width:100%; min-width:900px; display:block; }
</style>
</head>
<body><div class="frame">
<p class="eyebrow">[Type] · Insight</p>
<h1>[Diagram title]</h1>
<svg viewBox="0 0 1280 720" xmlns="http://www.w3.org/2000/svg" role="img" aria-labelledby="[slug]-title [slug]-desc">
  <title id="[slug]-title">[Diagram title]</title>
  <desc id="[slug]-desc">[One sentence saying what the diagram shows, in content terms.]</desc>
  <defs><!-- the three markers from section 6 --></defs>
  <rect width="100%" height="100%" fill="#FFFFFF"/>
  <!-- zones, then arrows, then nodes, then legend -->
</svg>
</div></body></html>
```

### Exporting to PNG or SVG

Export when asked or when the established project output contract or target document needs it. SVG export from standalone HTML: extract the first `<svg>` block, ensure `xmlns` and `viewBox`, keep `role`, `aria-labelledby`, `<title>` and `<desc>`, inject the Google Fonts `@import` inside `<defs><style>` with `&` escaped as `&amp;`, prepend the XML declaration, and write beside the source. PNG export from standalone HTML renders the original page with Playwright and screenshots the `<svg>` element, with a transparent background:

```python
from playwright.sync_api import sync_playwright
import sys, pathlib
src, out = sys.argv[1], sys.argv[2]
scale = float(sys.argv[3]) if len(sys.argv) > 3 else 2
with sync_playwright() as p:
    b = p.chromium.launch(); page = b.new_page(device_scale_factor=scale)
    page.goto(f"file://{pathlib.Path(src).resolve()}"); page.wait_for_load_state("networkidle")
    page.locator("svg").first.screenshot(path=out, omit_background=True); b.close()
```

Scale 2 for documents and projected slides, 3 for print and PDF handouts, never below 1 and never above 4. Pixel size is `viewBox` times scale, so the size decision was made when the diagram was drawn.

### Placing a figure in a Word document

Insight documents are A4 with 20mm margins, so the text column is about 170mm (6.69 inches) wide. Draw at `doc-wide` (1280 by 720) for a full-column figure, export at scale 3 (the page frame caps the SVG at 1200px, so the PNG comes out 3600 by 2025, same aspect), and replace the existing image in the unpacked `.docx` (`word/media/imageN.png`) so the relationship, caption and alt text survive; then set the drawing's `wp:extent` and `a:ext` so the height matches the new aspect ratio at the same width (EMU: width 6120000 keeps to the column; height = width times 720 divided by 1280 = 3442500). Text inside the PNG will render in Inter, not Arial; that is expected, the figure is an image.

### Generating the SVG

For anything beyond a handful of nodes, do not hand-type the SVG. Write a short Python generator with helpers for `zone`, `node`, `path`, `label` and `legend` that hold the tokens above and the 4px grid, lay the nodes out on named rows (for example row A at y=128, row B at y=288 on `doc-wide`), and emit the page shell. Rebuilding after a fix then takes one command, two figures in the same document share exact geometry, and the section 8 checks can run on every iteration.

## 10. Redrawing an existing diagram

For a draw.io, Mermaid, or image source, recover its content rather than copying its rendered layout. List the nodes, edges, containers, and direction from source data (upstream ships `scripts/drawio_extract.py` and `scripts/mermaid_extract.py`); for an image, inspect it and transcribe the visible information without guessing at illegible labels. Treat user-confirmed content as authoritative.

Before redrawing, inspect the requested reference and nearby diagram files. Use the reference for the topology and details the user identified, and use existing sibling diagrams for the theme and file conventions when the user asks for continuity. Keep source images untouched. For a new editorial redraw, discard source coordinates and renderer quirks while preserving every confirmed component and relationship. Never invent a component to fill a layout or silently drop one.

Set the four dials before a new redraw: format (html, svg, png, html+png), size preset, detail level (`faithful` up to 24 nodes zoned, `balanced` up to 12, `simplified` up to 7), and audience (engineer, mixed, executive, which governs wording, not count). For edits to an existing deliverable, retain its established dials unless the user requests a change. Report a fidelity ledger of anything merged, collapsed, or omitted. The connector rules never relax at any detail level.

## 11. Iterating on an existing diagram

Make the smallest requested visual change while preserving all unrelated labels, nodes, relationships, and style. For hierarchy and network diagrams, keep repeated boxes consistently sized and aligned, center labels as requested, and route connectors to the actual edge or center of their destination. After moving or resizing an element, recalculate its connector endpoints.

After each coherent edit batch, regenerate every requested or established companion output from the visual source of truth. Render and inspect the actual preview at its intended size. Check title and label consistency, spacing, padding, alignment, connector attachment, legibility, clipping, and fit within the canvas. XML or markup validation is necessary but does not replace visual inspection. Do not claim a visual check unless the rendered result was inspected.

When the user asks for a small iterative change, do not redesign, restyle, or regenerate unrelated diagrams. Confirm which source and companions were updated, note validation and privacy checks performed, and state any remaining limitation.
