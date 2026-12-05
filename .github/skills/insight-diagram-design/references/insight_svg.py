"""SVG generator helpers that hold the insight-diagram-design tokens.

Callers lay out nodes and emit a self-contained HTML page. Every coordinate
passed in should already sit on the 4px grid; the helpers do not round for you.
"""

import pathlib
import re

PAPER = "#FFFFFF"
PAPER_2 = "#F5F5F5"
INK = "#3E332D"
MUTED = "#6B625C"
SOFT = "#8F8781"
ACCENT = "#D40E8C"
LINK = "#5990F0"
RULE = "rgba(62,51,45,0.12)"

SANS = "'Inter', 'Greycliff CF', Arial, sans-serif"
MONO = "'Geist Mono', ui-monospace, monospace"

TREATMENTS = {
    "focal": dict(fill="rgba(212,14,140,0.08)", stroke=ACCENT),
    "backend": dict(fill=PAPER, stroke=INK),
    "store": dict(fill="rgba(62,51,45,0.05)", stroke=MUTED),
    "external": dict(fill="rgba(62,51,45,0.03)", stroke="rgba(62,51,45,0.30)"),
    "input": dict(fill="rgba(107,98,92,0.10)", stroke=SOFT),
    "optional": dict(fill="rgba(62,51,45,0.02)", stroke="rgba(62,51,45,0.20)", dash="4,3"),
    "security": dict(fill="rgba(212,14,140,0.05)", stroke="rgba(212,14,140,0.50)", dash="4,4"),
    "retired": dict(fill=PAPER, stroke="rgba(143,135,129,0.60)", dash="2,3"),
}

R = 8  # elbow radius

# Official Microsoft Azure icons bundled with the skill.
_ASSETS = pathlib.Path(__file__).resolve().parents[1] / "assets"
ICON_DIR = _ASSETS / "azure-icons"
ICON_DIRS = {"azure": ICON_DIR}


def alpha(color, a):
    """Return `color` at opacity `a` as an rgba() string."""
    if color.startswith("#"):
        r, g, b = (int(color[i:i + 2], 16) for i in (1, 3, 5))
        return f"rgba({r},{g},{b},{a:.2f})"
    m = re.match(r"rgba\((\d+),(\d+),(\d+),([\d.]+)\)", color.replace(" ", ""))
    r, g, b, a0 = m.groups()
    return f"rgba({r},{g},{b},{float(a0) * a:.2f})"


def _grid(v):
    return int(4 * ((v + 3) // 4))


def mono_width(text, size=8, tracking=0.06):
    """Rough advance width of a Geist Mono string, rounded up to a multiple of 8
    so a mask centred on a grid point keeps its edges on the 4px grid."""
    w = len(text) * (size * 0.6 + size * tracking) + 8
    return int(8 * ((w + 7) // 8))


def defs():
    return f"""  <defs>
    <marker id="arrow" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0, 8 3, 0 6" fill="{MUTED}"/></marker>
    <marker id="arrow-accent" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0, 8 3, 0 6" fill="{ACCENT}"/></marker>
    <marker id="arrow-link" markerWidth="8" markerHeight="6" refX="7" refY="3" orient="auto"><polygon points="0 0, 8 3, 0 6" fill="{LINK}"/></marker>
  </defs>
  <rect width="100%" height="100%" fill="{PAPER}"/>"""


def zone(x, y, w, h, label, pos="tl"):
    """Tier or grouping wash. `pos` is tl, tr, bl, br or an int x-centre for the label."""
    lw = mono_width(label, 7, 0.14)
    if pos == "tl":
        lx, ly = x + 16, y + 4
    elif pos == "tr":
        lx, ly = x + w - 16 - lw, y + 4
    elif pos == "bl":
        lx, ly = x + 16, y + h - 16
    elif pos == "br":
        lx, ly = x + w - 16 - lw, y + h - 16
    else:
        lx, ly = int(pos) - lw // 2, y + 4
    return f"""  <rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="rgba(62,51,45,0.02)" stroke="rgba(62,51,45,0.10)" stroke-width="0.8"/>
  <rect x="{lx}" y="{ly}" width="{lw}" height="12" rx="2" fill="{PAPER}"/>
  <text x="{lx + lw // 2}" y="{ly + 9}" fill="rgba(62,51,45,0.40)" font-size="7" font-family="{MONO}" text-anchor="middle" letter-spacing="0.14em">{label}</text>"""


def boundary(x, y, w, h, label):
    """Trust boundary drawn with the security treatment."""
    t = TREATMENTS["security"]
    lw = mono_width(label, 7, 0.14)
    lx, ly = x + 16, y + 4
    return f"""  <rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="{t['fill']}" stroke="{t['stroke']}" stroke-width="1" stroke-dasharray="{t['dash']}"/>
  <rect x="{lx}" y="{ly}" width="{lw}" height="12" rx="2" fill="{PAPER}"/>
  <text x="{lx + lw // 2}" y="{ly + 9}" fill="{alpha(ACCENT, 0.7)}" font-size="7" font-family="{MONO}" text-anchor="middle" letter-spacing="0.14em">{label}</text>"""


_icon_instances = 0


def icon(slug, x, y, size=24, platform="azure"):
    """Inline an official Azure icon as a nested <svg> at (x, y).

    The artwork is untouched; only the outer wrapper and <title> go, and the
    icon's internal ids (gradients, clip paths) get a per-instance prefix so
    the same icon can appear twice on one page without duplicate ids."""
    global _icon_instances
    _icon_instances += 1
    src = (ICON_DIRS[platform] / f"{slug}.svg").read_text()
    m = re.search(r"<svg[^>]*viewBox=\"([^\"]+)\"[^>]*>(.*)</svg>\s*$", src, re.S)
    vb, inner = m.groups()
    inner = re.sub(r"<title>.*?</title>", "", inner, flags=re.S).strip()
    prefix = f"i{_icon_instances}-"
    for old in set(re.findall(r'\bid="([^"]+)"', inner)):
        inner = inner.replace(f'id="{old}"', f'id="{prefix}{old}"')
        inner = inner.replace(f"url(#{old})", f"url(#{prefix}{old})")
        inner = inner.replace(f'href="#{old}"', f'href="#{prefix}{old}"')
    return f'<svg x="{x}" y="{y}" width="{size}" height="{size}" viewBox="{vb}" aria-hidden="true">{inner}</svg>'


def node(x, y, w, h, name, sub=None, tag=None, kind="backend", icon_slug=None, icon_platform="azure"):
    """Node box. With `icon_slug` the box is the 96px icon variant: icon 24px
    centred with its top at y+16, name baseline y+62, sublabel y+78."""
    t = TREATMENTS[kind]
    stroke = t["stroke"]
    dash = f' stroke-dasharray="{t["dash"]}"' if t.get("dash") else ""
    cx, cy = x + w // 2, y + h // 2
    text_fill = SOFT if kind == "retired" else INK
    out = [
        f'  <rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{PAPER}"/>',
        f'  <rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{t["fill"]}" stroke="{stroke}" stroke-width="1"{dash}/>',
    ]
    if tag and kind != "retired":
        tw = max(24, _grid(len(tag) * 5 + 10))
        out.append(f'  <rect x="{x + 8}" y="{y + 6}" width="{tw}" height="12" rx="2" fill="transparent" stroke="{alpha(stroke, 0.40)}" stroke-width="0.8"/>')
        out.append(f'  <text x="{x + 8 + tw // 2}" y="{y + 15}" fill="{alpha(stroke, 0.8)}" font-size="7" font-family="{MONO}" text-anchor="middle" letter-spacing="0.08em">{tag}</text>')
    if icon_slug and not (ICON_DIRS[icon_platform] / f"{icon_slug}.svg").exists():
        import sys
        print(f"warning: no bundled icon '{icon_slug}' under {icon_platform}, drawing {name!r} in the plain layout", file=sys.stderr)
        icon_slug = None
    if icon_slug:
        out.append("  " + icon(icon_slug, cx - 12, y + 16, platform=icon_platform))
        out.append(f'  <text x="{cx}" y="{y + 62}" fill="{text_fill}" font-size="12" font-weight="600" font-family="{SANS}" text-anchor="middle">{name}</text>')
        if sub:
            out.append(f'  <text x="{cx}" y="{y + 78}" fill="{MUTED}" font-size="9" font-family="{MONO}" text-anchor="middle">{sub}</text>')
    elif sub:
        out.append(f'  <text x="{cx}" y="{cy + 2}" fill="{text_fill}" font-size="12" font-weight="600" font-family="{SANS}" text-anchor="middle">{name}</text>')
        out.append(f'  <text x="{cx}" y="{cy + 18}" fill="{MUTED}" font-size="9" font-family="{MONO}" text-anchor="middle">{sub}</text>')
    else:
        out.append(f'  <text x="{cx}" y="{cy + 8}" fill="{text_fill}" font-size="12" font-weight="600" font-family="{SANS}" text-anchor="middle">{name}</text>')
    return "\n".join(out)


def _seg(p, q, hops):
    """Emit path commands for one orthogonal segment, with hops at the given crossings."""
    (x1, y1), (x2, y2) = p, q
    cmds = []
    if y1 == y2:
        step = 1 if x2 > x1 else -1
        sweep = 1 if step > 0 else 0
        for hx in sorted(hops, reverse=step < 0):
            cmds.append(f"H {hx - R * step}")
            cmds.append(f"a {R},{R} 0 0,{sweep} {2 * R * step},0")
        cmds.append(f"H {x2}")
    else:
        step = 1 if y2 > y1 else -1
        sweep = 1 if step > 0 else 0
        for hy in sorted(hops, reverse=step < 0):
            cmds.append(f"V {hy - R * step}")
            cmds.append(f"a {R},{R} 0 0,{sweep} 0,{2 * R * step}")
        cmds.append(f"V {y2}")
    return cmds


def path(points, color=MUTED, width=1, dash=None, marker=True, bidirectional=False, hops=None):
    """Orthogonal polyline through `points` with r=8 quarter-arc bends.

    `hops` maps a segment index to a list of crossing coordinates (x for a
    horizontal segment, y for a vertical one) where the line hops over another.
    """
    hops = hops or {}
    pts = list(points)
    d = [f"M {pts[0][0]},{pts[0][1]}"]
    for i in range(1, len(pts)):
        p, q = pts[i - 1], pts[i]
        is_last = i == len(pts) - 1
        # shorten the segment end before a bend, then arc through the corner
        if not is_last:
            n = pts[i + 1]
            if p[1] == q[1]:  # horizontal into a bend
                sx = 1 if q[0] > p[0] else -1
                sy = 1 if n[1] > q[1] else -1
                stop = (q[0] - R * sx, q[1])
                d += _seg(p, stop, hops.get(i - 1, []))
                d.append(f"Q {q[0]},{q[1]} {q[0]},{q[1] + R * sy}")
                pts[i] = (q[0], q[1] + R * sy)
            else:  # vertical into a bend
                sy = 1 if q[1] > p[1] else -1
                sx = 1 if n[0] > q[0] else -1
                stop = (q[0], q[1] - R * sy)
                d += _seg(p, stop, hops.get(i - 1, []))
                d.append(f"Q {q[0]},{q[1]} {q[0] + R * sx},{q[1]}")
                pts[i] = (q[0] + R * sx, q[1])
        else:
            d += _seg(p, q, hops.get(i - 1, []))
    marker_id = {MUTED: "arrow", ACCENT: "arrow-accent", LINK: "arrow-link"}.get(color, "arrow")
    attrs = f'fill="none" stroke="{color}" stroke-width="{width}"'
    if dash:
        attrs += f' stroke-dasharray="{dash}"'
    if marker:
        if bidirectional:
            attrs += f' marker-start="url(#{marker_id})"'
        attrs += f' marker-end="url(#{marker_id})"'
    return f'  <path d="{" ".join(d)}" {attrs}/>'


def label(text, x, y, orient="h", side="right"):
    """Arrow annotation on an opaque mask.

    orient "h": centred at x on a horizontal segment at y, mask 14px above the stroke.
    orient "v": beside a vertical segment at x, centred vertically on y.
    """
    w = mono_width(text)
    if orient == "h":
        return (f'  <rect x="{x - w // 2}" y="{y - 20}" width="{w}" height="12" rx="2" fill="{PAPER}"/>\n'
                f'  <text x="{x}" y="{y - 11}" fill="{SOFT}" font-size="8" font-family="{MONO}" text-anchor="middle" letter-spacing="0.06em">{text}</text>')
    # beside a vertical: mask from y-8 to y+8 keeps every edge on the 4px grid
    if side == "right":
        return (f'  <rect x="{x + 8}" y="{y - 8}" width="{w}" height="16" rx="2" fill="{PAPER}"/>\n'
                f'  <text x="{x + 12}" y="{y + 3}" fill="{SOFT}" font-size="8" font-family="{MONO}" text-anchor="start" letter-spacing="0.06em">{text}</text>')
    return (f'  <rect x="{x - 8 - w}" y="{y - 8}" width="{w}" height="16" rx="2" fill="{PAPER}"/>\n'
            f'  <text x="{x - 12}" y="{y + 3}" fill="{SOFT}" font-size="8" font-family="{MONO}" text-anchor="end" letter-spacing="0.06em">{text}</text>')


def callout(lines, x, y):
    """Editorial aside in Roboto Slab italic; at most two per diagram."""
    out = []
    for i, line in enumerate(lines):
        out.append(f'  <text x="{x}" y="{y + i * 20}" fill="{MUTED}" font-size="14" font-style="italic" font-family="\'Roboto Slab\', \'Klinic Slab\', Georgia, serif">{line}</text>')
    return "\n".join(out)


def legend(items, y, x0=64, width=1280, spacing=160):
    """Bottom strip. items: list of (swatch, text); swatch is 'arrow', 'link',
    'accent-arrow', 'dashed' or a treatment name."""
    out = [
        f'  <line x1="{x0 - 16}" y1="{y}" x2="{width - (x0 - 16)}" y2="{y}" stroke="{RULE}" stroke-width="1"/>',
        f'  <text x="{x0}" y="{y + 27}" fill="{MUTED}" font-size="8" font-family="{MONO}" letter-spacing="0.14em">LEGEND</text>',
    ]
    x = x0 + 120
    for swatch, text in items:
        yc = y + 24
        if swatch in ("arrow", "link", "accent-arrow", "dashed"):
            color = {"arrow": MUTED, "link": LINK, "accent-arrow": ACCENT, "dashed": MUTED}[swatch]
            dash = ' stroke-dasharray="5,4"' if swatch == "dashed" else ""
            mk = {"arrow": "arrow", "link": "arrow-link", "accent-arrow": "arrow-accent", "dashed": "arrow"}[swatch]
            out.append(f'  <line x1="{x}" y1="{yc}" x2="{x + 28}" y2="{yc}" stroke="{color}" stroke-width="1"{dash} marker-end="url(#{mk})"/>')
        else:
            t = TREATMENTS[swatch]
            dash = f' stroke-dasharray="{t["dash"]}"' if t.get("dash") else ""
            out.append(f'  <rect x="{x}" y="{yc - 8}" width="28" height="16" rx="4" fill="{t["fill"]}" stroke="{t["stroke"]}" stroke-width="1"{dash}/>')
        out.append(f'  <text x="{x + 40}" y="{yc + 3}" fill="{MUTED}" font-size="8" font-family="{MONO}" letter-spacing="0.06em">{text}</text>')
        x += spacing
    return "\n".join(out)


def page(slug, title, eyebrow, desc, body, w=1280, h=720):
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>{title}</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=Geist+Mono:wght@400;500;600&family=Roboto+Slab:wght@400&display=swap" rel="stylesheet">
<style>
  *, *::before, *::after {{ box-sizing: border-box; margin: 0; padding: 0; }}
  :root {{ --paper:#FFFFFF; --paper-2:#F5F5F5; --ink:#3E332D; --muted:#6B625C; --soft:#8F8781; --accent:#D40E8C; --link:#5990F0;
          --sans:{SANS}; --mono:{MONO}; --slab:'Roboto Slab','Klinic Slab',Georgia,serif; }}
  body {{ font-family:var(--sans); background:var(--paper); color:var(--ink); min-height:100vh; display:flex; align-items:center; justify-content:center; padding:3rem 2rem; }}
  .frame {{ max-width:1200px; width:100%; }}
  .eyebrow {{ font-family:var(--mono); font-size:0.66rem; font-weight:500; letter-spacing:0.18em; text-transform:uppercase; color:var(--muted); margin-bottom:0.5rem; }}
  h1 {{ font-family:var(--sans); font-size:clamp(1.5rem,2.4vw + 0.75rem,1.75rem); font-weight:600; letter-spacing:-0.02em; line-height:1.15; margin-bottom:1.5rem; }}
  .frame > svg {{ width:100%; min-width:900px; display:block; }}
</style>
</head>
<body><div class="frame">
<p class="eyebrow">{eyebrow}</p>
<h1>{title}</h1>
<svg viewBox="0 0 {w} {h}" xmlns="http://www.w3.org/2000/svg" role="img" aria-labelledby="{slug}-title {slug}-desc">
  <title id="{slug}-title">{title}</title>
  <desc id="{slug}-desc">{desc}</desc>
{defs()}
{body}
</svg>
</div></body></html>
"""
