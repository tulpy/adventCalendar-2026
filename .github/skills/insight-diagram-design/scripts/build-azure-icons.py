#!/usr/bin/env python3
# Copyright (c) 2026 Microsoft Corporation. All rights reserved.
# SPDX-License-Identifier: MIT

"""Copy the official Microsoft Azure Architecture Icons into the skill assets.

Usage:
    uv run scripts/build-azure-icons.py /path/to/Azure_Public_Service_Icons [/path/to/Entra_icons ...]

The main pack is published at https://learn.microsoft.com/azure/architecture/icons/.
Microsoft Entra icons are linked from
https://learn.microsoft.com/entra/architecture/architecture-icons. The AZ Icons
catalog at https://az-icons.com/ indexes the same Azure pack. SVG files are copied
unmodified, as Microsoft's terms of use require; only file names change. Existing
stable slugs are retained and every source icon is also indexed under its
normalized service name. Re-run after downloading a newer pack to refresh the set.
"""

import argparse
import collections
import hashlib
import json
import pathlib
import re
import shutil
import sys

# slug -> alternatives separated by "|". Each alternative must match the WHOLE
# official service name (the file name after "NNNNN-icon-service-", or the
# whole file name for the Entra pack), case-insensitively. Alternatives are
# tried in order, so put the preferred current name first and legacy names
# after it. The pack repeats some icons across category folders; the first
# file that matches the winning alternative is used.
CATALOGUE = {
    # identity, users, clients
    "entra-id": r"Microsoft Entra ID color icon\.svg|Microsoft-Entra-ID\.svg|Entra-ID\.svg|Azure-Active-Directory\.svg",
    "entra-id-governance": r"Microsoft Entra ID Governance color icon\.svg",
    "entra-verified-id": r"Microsoft Entra Verified ID color icon\.svg",
    "entra-workload-id": r"Microsoft Entra Workload ID color icon\.svg",
    "entra-id-b2c": r"Azure-AD-B2C\.svg",
    "managed-identities": r"(Entra-)?Managed-Identities\.svg",
    "app-registrations": r"App-Registrations\.svg",
    "users": r"Users\.svg",
    "groups": r"Groups\.svg",
    "browser": r"Browser\.svg",
    "globe": r"Globe-Success\.svg",
    # compute and containers
    "virtual-machines": r"Virtual-Machine\.svg",
    "vm-scale-sets": r"VM-Scale-Sets\.svg",
    "app-services": r"App-Services\.svg",
    "app-service-plans": r"App-Service-Plans\.svg",
    "static-web-apps": r"Static-Apps\.svg",
    "function-apps": r"Function-Apps\.svg",
    "logic-apps": r"Logic-Apps\.svg",
    "container-apps": r"Worker-Container-App\.svg",
    "container-apps-environments": r"Container-Apps-Environments\.svg",
    "container-apps-sandboxes": r"ACA-Sandboxes\.svg",
    "container-instances": r"Container-Instances\.svg",
    "container-registries": r"Container-Registries\.svg",
    "kubernetes-services": r"Kubernetes-Services\.svg",
    "batch-accounts": r"Batch-Accounts\.svg",
    # integration and messaging
    "api-management": r"API-Management-Services\.svg",
    "service-bus": r"Azure-Service-Bus\.svg",
    "event-hubs": r"Event-Hubs\.svg",
    "event-grid-topics": r"Event-Grid-Topics\.svg",
    "app-configuration": r"App-Configuration\.svg",
    "signalr": r"SignalR\.svg",
    "relays": r"Relays\.svg",
    # data
    "storage-accounts": r"Storage-Accounts\.svg",
    "blob-block": r"Blob-Block\.svg",
    "azure-files": r"Azure-Fileshares\.svg|Storage-Files\.svg",
    "data-lake-storage": r"Data-Lake-Storage-Gen1\.svg",
    "cosmos-db": r"Azure-Cosmos-DB\.svg",
    "sql-database": r"SQL-Database\.svg",
    "sql-managed-instance": r"SQL-Managed-Instance\.svg",
    "sql-server": r"SQL-Server\.svg",
    "postgresql": r"Azure-Database-PostgreSQL-Server\.svg",
    "mysql": r"Azure-Database-MySQL-Server\.svg",
    "cache-redis": r"Cache-Redis\.svg",
    "data-factory": r"Data-Factories\.svg",
    "synapse-analytics": r"Azure-Synapse-Analytics\.svg",
    "databricks": r"Azure-Databricks\.svg",
    "data-explorer": r"Azure-Data-Explorer-Clusters\.svg",
    "stream-analytics": r"Stream-Analytics-Jobs\.svg",
    "purview": r"Azure-Purview-Accounts\.svg|Microsoft-Purview\.svg",
    "power-bi": r"Power-BI-Embedded\.svg",
    "microsoft-fabric": r"Microsoft-Fabric\.svg|Fabric\.svg",
    # ai
    "azure-openai": r"Azure-OpenAI\.svg",
    "ai-foundry": r"AI-Foundry\.svg|AI-Studio\.svg",
    "ai-services": r"AI-Services\.svg|Cognitive-Services\.svg",
    "ai-search": r"Cognitive-Search\.svg|AI-Search\.svg",
    "content-safety": r"Content-Safety\.svg",
    "document-intelligence": r"Document-Intelligence\.svg|Form-Recognizers\.svg",
    "language": r"Language\.svg",
    "speech": r"Speech-Services\.svg",
    "computer-vision": r"Computer-Vision\.svg",
    "translator": r"Translator-Text\.svg",
    "machine-learning": r"Machine-Learning\.svg",
    "workspaces": r"Workspaces\.svg",
    "bot-services": r"Bot-Services\.svg",
    # networking
    "virtual-networks": r"Virtual-Networks\.svg",
    "subnet": r"Subnet\.svg",
    "network-security-groups": r"Network-Security-Groups\.svg",
    "private-endpoints": r"Private-Endpoints\.svg",
    "private-link": r"Private-Link\.svg",
    "load-balancers": r"Load-Balancers\.svg",
    "load-balancer-hub": r"Load-Balancer-Hub\.svg",
    "application-gateways": r"Application-Gateways\.svg",
    "front-door": r"Front-Door-and-CDN-Profiles\.svg",
    "web-application-firewall": r"Web-Application-Firewall-Policies\(WAF\)\.svg",
    "web-application-firewall-policieswaf": r"Web-Application-Firewall-Policies\(WAF\)\.svg",
    "virtual-enclaves": r"Azure-Enclaves\.svg",
    "firewalls": r"Firewalls\.svg",
    "bastions": r"Bastions\.svg",
    "dns-zones": r"DNS-Zones\.svg",
    "private-dns-zones": r"Private-DNS-Zones\.svg",
    "public-ip-addresses": r"Public-IP-Addresses\.svg",
    "nat-gateway": r"NAT\.svg",
    "vpn-gateway": r"Virtual-Network-Gateways\.svg",
    "expressroute": r"ExpressRoute-Circuits\.svg",
    "traffic-manager": r"Traffic-Manager-Profiles\.svg",
    "cdn-profiles": r"CDN-Profiles\.svg",
    # security, management, monitoring
    "key-vaults": r"Key-Vaults\.svg",
    "defender": r"Microsoft-Defender-for-Cloud\.svg",
    "sentinel": r"Azure-Sentinel\.svg|Microsoft-Sentinel\.svg",
    "policy": r"Policy\.svg",
    "monitor": r"Monitor\.svg",
    "application-insights": r"Application-Insights\.svg",
    "log-analytics": r"Log-Analytics-Workspaces\.svg",
    "automation-accounts": r"Automation-Accounts\.svg",
    "backup": r"Recovery-Services-Vaults\.svg",
    "cost-management": r"Cost-Management-and-Billing\.svg",
    "advisor": r"Advisor\.svg",
    "resource-groups": r"Resource-Groups\.svg",
    "service-group-relationships": r"Service-Group-Relationships\.svg",
    "subscriptions": r"Subscriptions\.svg",
    "management-groups": r"Management-Groups\.svg",
    "azure-arc": r"Azure-Arc\.svg",
    "devops": r"Azure-DevOps\.svg",
    "github": r"GitHub\.svg",
}


def service_name(file: pathlib.Path) -> str:
    """Return a pack filename without its numeric service prefix."""
    return re.sub(r"^\d+\s*-icon-service-", "", file.name, flags=re.IGNORECASE)


def icon_slug(file: pathlib.Path) -> str:
    """Normalize an official icon filename to a kebab-case slug."""
    name = pathlib.Path(service_name(file)).stem.casefold()
    return re.sub(r"-+", "-", re.sub(r"[^a-z0-9]+", "-", name)).strip("-")


def icon_metadata(file: pathlib.Path, slug: str) -> dict[str, str | None]:
    match = re.match(r"^(\d+)\s*-icon-service-(.+)\.svg$", file.name, re.IGNORECASE)
    official_name = match.group(2) if match else pathlib.Path(service_name(file)).stem
    return {
        "file": f"{slug}.svg",
        "official_name": official_name.replace("-", " "),
        "official_id": match.group(1) if match else None,
        "source": file.name,
    }


def create_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "packs",
        nargs="+",
        type=pathlib.Path,
        help="extracted Azure or Entra icon pack directories",
    )
    return parser


def run(packs: list[pathlib.Path]) -> int:
    files = []
    for pack in packs:
        root = pack / "Icons" if (pack / "Icons").is_dir() else pack
        if not root.is_dir():
            print(f"icon pack directory not found: {root}", file=sys.stderr)
            return 2
        files.extend(
            sorted(
                file
                for file in root.rglob("*.svg")
                if not any(part.casefold() == "bw" for part in file.parts)
                and not re.search(r"(?:^|[-_ ])bw(?:[-_ ]|$)", file.stem, re.IGNORECASE)
            )
        )
    if not files:
        print("no color SVG icons found in the supplied packs", file=sys.stderr)
        return 2

    unique_files = []
    seen_sources = set()
    for file in files:
        source_key = (file.name, hashlib.sha256(file.read_bytes()).digest())
        if source_key not in seen_sources:
            unique_files.append(file)
            seen_sources.add(source_key)

    out = pathlib.Path(__file__).resolve().parents[1] / "assets/azure-icons"
    out.mkdir(parents=True, exist_ok=True)
    index_path = out / "index.json"
    try:
        existing_index = json.loads(index_path.read_text(encoding="utf-8")) if index_path.exists() else {}
    except (OSError, json.JSONDecodeError) as error:
        print(f"could not read existing icon index: {error}", file=sys.stderr)
        return 1

    index: dict[str, dict[str, str | None]] = {}
    missing = []
    for slug, pattern in CATALOGUE.items():
        f = None
        for alt in pattern.split("|"):
            rx = re.compile(alt, re.I)
            hits = [c for c in files if rx.fullmatch(service_name(c))]
            if hits:
                f = hits[0]
                break
        if f is None:
            previous = existing_index.get(slug) if isinstance(existing_index, dict) else None
            if isinstance(previous, dict):
                previous_file = previous.get("file")
                if (
                    isinstance(previous_file, str)
                    and pathlib.Path(previous_file).name == previous_file
                    and (out / previous_file).is_file()
                ):
                    index[slug] = {
                        "file": previous_file,
                        "official_name": previous.get("official_name")
                        if isinstance(previous.get("official_name"), str)
                        else previous_file,
                        "official_id": previous.get("official_id")
                        if isinstance(previous.get("official_id"), str)
                        else None,
                        "source": previous.get("source")
                        if isinstance(previous.get("source"), str)
                        else previous_file,
                    }
                    continue
            missing.append(slug)
            continue
        shutil.copyfile(f, out / f"{slug}.svg")
        index[slug] = icon_metadata(f, slug)

    slug_counts = collections.Counter(icon_slug(file) for file in unique_files)
    for file in unique_files:
        base_slug = icon_slug(file)
        if not base_slug:
            print(f"could not derive an icon name from {file.name}", file=sys.stderr)
            return 1

        source_data = file.read_bytes()
        slug = base_slug
        metadata = icon_metadata(file, slug)
        existing_entry = index.get(base_slug)
        existing_file = existing_entry.get("file") if existing_entry else None
        if (
            slug_counts[base_slug] == 1
            and isinstance(existing_file, str)
            and (out / existing_file).is_file()
            and (out / existing_file).read_bytes() == source_data
        ):
            continue
        if slug_counts[base_slug] > 1 or slug in index:
            official_id = metadata["official_id"]
            suffix = official_id or hashlib.sha256(file.read_bytes()).hexdigest()[:8]
            slug = f"{base_slug}-{suffix}"
            metadata = icon_metadata(file, slug)
            suffix_number = 2
            while slug in index:
                slug = f"{base_slug}-{suffix}-{suffix_number}"
                metadata = icon_metadata(file, slug)
                suffix_number += 1
        existing_file = index.get(slug, {}).get("file")
        if isinstance(existing_file, str) and (out / existing_file).is_file():
            if (out / existing_file).read_bytes() == source_data:
                continue
        shutil.copyfile(file, out / f"{slug}.svg")
        index[slug] = metadata

    index_path.write_text(json.dumps(index, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"indexed {len(unique_files)} source SVGs and {len(index)} names in {out}")
    if missing:
        print("no source found for:", ", ".join(missing), file=sys.stderr)
    return 0


if __name__ == "__main__":
    args = create_parser().parse_args()
    sys.exit(run([pack.expanduser() for pack in args.packs]))
