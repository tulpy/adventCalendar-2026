---
layout: post
title: "One Registry, Two Bicep Workflows: Publishing Bicep Modules with OCI"
categories: [draft]
author: stephentulp
excerpt: "Use GitHub Container Registry for versioned Bicep modules."
tags: azure iac platformEngineering GitHub bicep OCI
image: /assets/images/advent-calendar/2026/11-12-2026.png
---

Container registries are no longer limited to container images. They also
distribute Helm charts, signatures, software bills of materials, and other
Open Container Initiative (OCI) artifacts. Bicep's experimental `ociEnabled`
feature brings reusable modules into that model.

Platform Teams that already use GitHub Container Registry (GHCR) can publish versioned
Bicep artifacts beside the rest of their internal software packages. In this
post, we will walk through the module workflow for publishing Bicep modules to GHCR.

> [!WARNING]
> OCI support in Bicep is experimental and may change in future releases, please use with caution.

## Why Use an OCI Registry?

Bicep has supported private module registries backed by Azure Container
Registry for a while now. We have used this internally for some of our assets to publish custom
modules for developers and consumers to use but outside of mature Platform teams it wasnt addopted that much.

Some of these challenges were;

- Because its an Azure resource it had a cost, albeit a small one.
- security and setttings were tied to Azure
- Where it is hosted.

Adding an OCI-compatible registry such as GHCR can make sense when
your Bicep modules already live beside GitHub source code, issues, workflows,
and release automation.

An OCI registry gives each module:

- A stable repository name
- Immutable or semantic versions
- Access controls
- A familiar pull and publish workflow
- A package that can be promoted and audited with the rest of the software
  delivery process

The GHCR does not replace the repository holding the Bicep source modules, it
provides a versioned distribution mechanism for compiled modules that can be consumed independently of the source repository.

<DIAGRAM>

## Enable OCI Registry Support

Add `ociEnabled` to the `bicepconfig.json` that applies to the Bicep files:

```json
{
  "experimentalFeaturesEnabled": {
    "ociEnabled": true
  }
}
```

The Bicep CLI warns when experimental features are enabled. That warning is
expected.

## How OCI Registry Support Changes Authentication

By default, Bicep uses the Azure Container Registry SDK for registry
operations. Enabling `ociEnabled` switches all OCI registry traffic, including
ACR and Microsoft Container Registry, to ORAS transport.

The authentication path does not change for every registry:

- ACR uses Azure credentials, including managed identities.
- MCR supports anonymous access for public artifacts.
- GHCR and self-hosted OCI registries use Docker-compatible credentials.

With the feature active, registry failures do not fall back to the ACR SDK.
Validate the complete publish, restore, build, and deployment path before
adopting the feature.

## Authenticate with GHCR

Create a GitHub personal access token with the package permissions required for
the operation. Publishing requires `write:packages`; pulling a private package
requires `read:packages`.

Keep the token in an environment variable or secret store. Do not place it
directly in documentation, scripts, or source control.

```bash
export CR_PAT='value-from-your-secret-store'
echo "$CR_PAT" | docker login ghcr.io \
  --username USERNAME \
  --password-stdin
```

The Docker credential store created by this login is available to Bicep for
subsequent registry operations.

For GitHub Actions, prefer the automatically issued `GITHUB_TOKEN` and grant
the package permission explicitly:

```yaml
permissions:
  contents: read
  packages: write
```

## Publish a Module

A Bicep registry reference uses this structure:

```text
br:<registry-host>/<repository>:<tag>
```

For the spoke networking module in this repository, publish to a repository
named `modules/spoke-networking`:

```bash
bicep publish \
  src/modules/spokeNetworking/spokeNetworking.bicep \
  --target br:ghcr.io/tulpy/modules/spoke-networking:v1
```

The target has four parts:

- `br:` selects the Bicep registry scheme
- `ghcr.io` is the OCI registry host
- `tulpy/modules/spoke-networking` is the package repository
- `v1` is the published version

Treat version tags as release artifacts. A consumer should know exactly what
module it is restoring, so prefer semantic versions such as `v1` over a
moving `latest` tag.

You can also attach a documentation link:

```bash
bicep publish \
  src/modules/spokeNetworking/spokeNetworking.bicep \
  --target br:ghcr.io/tulpy/modules/spoke-networking:v1 \
  --documentation-uri https://example.com/platform/bicep/spoke-networking
```

## Consume the Module

Reference the registry module in another Bicep file in the same way as a module
published to Azure Container Registry. In the example we will consume a spoke network 
as part of the Platform Identity orchestration module.

```bicep
module spokeNetworking 'br:ghcr.io/tulpy/modules/spoke-networking:v1' = {
  name: 'spoke-networking'
  params: {
    location: 'australiaeast'
    tags: {
      workload: 'platform'
      environment: 'production'
    }
  }
}
```

Supply the parameters required by the module just as you would for a local
module reference. The parameter contract stays with the published artifact, so
the same version produces the same compiled module for every consumer.

## Inspect the Package in GHCR

GHCR stores an OCI artifact rather than a directory of ordinary files. Use the
GitHub Packages page for a package-oriented view:

<DIAGRAM>

You can also install [ORAS](https://oras.land) to inspect the OCI manifest and tags from the
command line:

List the published versions:

```bash
oras repo tags ghcr.io/tulpy/modules/spoke-networking
```

Inspect the selected manifest:

```bash
oras manifest fetch \
  ghcr.io/tulpy/modules/spoke-networking:v1 \
  --pretty
```

<DIAGRAM>

The manifest describes the OCI layers associated with the Bicep artifact. It is
the registry equivalent of package metadata, not a conventional source-code tree.

## Publish from GitHub Actions

Publishing from a workflow turns the registry operation into a repeatable
release step. A minimal pattern is:

```yaml
name: Publish Bicep module

on:
  workflow_dispatch:
  push:
    tags:
      - "v*"

permissions:
  contents: read
  packages: write

jobs:
  publish:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Log in to GHCR
        uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - name: Install Bicep
        run: az bicep install

      - name: Publish module
        run: |
          bicep publish \
            src/modules/spokeNetworking/spokeNetworking.bicep \
            --target "br:ghcr.io/${{ github.repository_owner }}/modules/spoke-networking:${{ github.ref_name }}"
```

Add validation before publishing:

```bash
bicep lint src/modules/spokeNetworking/spokeNetworking.bicep
bicep build src/modules/spokeNetworking/spokeNetworking.bicep
```

A more complete release workflow can lint the source, compile it, run policy
checks, create a release, and publish only when all required checks pass.

## Final Thoughts

The `ociEnabled` feature makes Bicep feel less like a collection of repository
files and more like a module ecosystem. GHCR can become a natural distribution
point when modules and their automation already live in GitHub, while consumers
continue to use the familiar `br:` registry syntax.

The capability is still experimental, so keep the feature gate and Bicep
version visible in your platform engineering standards. Start with a small
non-critical module, test the complete release and restore path in CI, and
measure the operational fit before adopting it broadly.
