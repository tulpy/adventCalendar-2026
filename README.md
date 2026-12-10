---
title: Azure Landing Zone Bicep Infrastructure
description: Bicep infrastructure, reusable modules, and deployment workflows for Azure platform identity and related landing-zone resources.
ms.date: "2026-12-08"
ms.topic: overview
keywords:
  - Azure
  - Bicep
  - Azure Landing Zones
  - deployment stacks
estimated_reading_time: 6
---

## Overview

This repository contains Bicep infrastructure and CI/CD workflows for Azure
Landing Zone platform identity resources. The primary deployment is a
subscription-scope orchestration template that composes resource groups,
subscription tags, networking, and optional platform services.

The repository also contains reusable Bicep modules, OCI module configuration,
generated Bicep documentation, and an experimental Microsoft Entra Entitlement
Management local-deploy example.

## Repository layout

* [`gh-azdo/src/`](./gh-azdo/src/) contains the platform identity orchestration
  template, parameters, and modules packaged by the deployment pipelines.
* [`.github/workflows/`](./.github/workflows/) contains GitHub Actions for
  building artifacts, deploying infrastructure, and publishing modules.
* [`.azuredevops/`](./.azuredevops/) contains the Azure DevOps release pipeline
  and reusable build and deployment templates.
* [`oci/src/modules/`](./oci/src/modules/) contains Bicep modules configured
  for OCI registry publishing.
* [`oci/local Deploy/Example/`](./oci/local%20Deploy/Example/README.md) contains
  the experimental local-deploy Entitlement Management sample and usage guide.
* [`bicep docs/docs/`](./bicep%20docs/docs/) contains generated Bicep reference
  documentation.
* [`scripts/`](./scripts/) contains infrastructure packaging and deployment
  workflow regression tests.

The main platform deployment entry points are
[platformIdentity.bicep](./gh-azdo/src/orchestration/platformIdentity/platformIdentity.bicep)
and
[platformIdentity.bicepparam](./gh-azdo/src/configuration/platform/platformIdentity.bicepparam).
Review the parameter file before deploying. It contains environment-specific
subscription and network configuration that must match your Azure environment.

## Deployment workflows

### GitHub Actions

The standard [release workflow](./.github/workflows/release.yml) is manual-only
to avoid running a second deployment automatically for the same infrastructure.
It builds the infrastructure artifact, previews changes, and deploys on `main`.

The separate [deployment stack workflow](./.github/workflows/release-stack.yml)
runs on pushes to `main` and can also be started manually.
It previews the stack and creates or updates it on `main`. The
stack uses the stable name `platform-identity`, detaches resources and resource
groups that are no longer managed, and applies `denyWriteAndDelete` settings.
The deployment job follows a successful preview without an interactive
confirmation step. Configure required reviewers on the `platform_identity`
GitHub environment if deployment approval is required.

Configure these GitHub repository or organization variables:

* `LOCATION` sets the Azure deployment location.
* `IDENTITY_SUB_ID` sets the subscription targeted by the platform deployment.
  Keep it aligned with the subscription in the Bicep parameter file.
* `IDENTITY_APP_REG` optionally lists Microsoft Entra principal object IDs
  excluded from the stack deny assignment. Separate the IDs with commas and
  supply no more than five. For an application, use its service principal
  object ID, not its application (client) ID.

The workflows also require the `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and
`AZURE_SUBSCRIPTION_ID` secrets for Azure OIDC login. Configure the
`platform_identity` environment and its protection rules as needed. The Azure
identity must have the permissions required to deploy the template and preview
stack changes. Because the stack uses an active deny mode, grant the identity
the Azure Deployment Stack Owner role or equivalent permissions to manage deny
settings.

Do not run the standard release and stack deployment concurrently against the
same resources. The GitHub workflows share a concurrency group, but the
Azure DevOps pipeline is managed separately.

### Azure DevOps

The [Azure DevOps release pipeline](./.azuredevops/release.yml) runs on pushes
to `main`, builds the infrastructure artifact, previews changes, and deploys
the standard Bicep deployment. Configure the `location` variable and
`platformServiceConnection_Identity` service connection described in
[platform-variables.yml](./.azuredevops/platform-variables.yml). Also set the
`IDENTITY_SUB_ID` pipeline variable and ensure it matches the subscription in
the Bicep parameter file.

Choose one automatic deployment pipeline for a given release. The GitHub
standard release and Azure DevOps release target the same platform
infrastructure.

## Local checks

Run the deployment workflow contract tests from the repository root:

```bash
ruby scripts/tests/deployment-stack.rb
```

The test checks the stack workflow configuration, input forwarding, and
validation of excluded-principal settings. GitHub workflow runs also execute
Super-Linter and package the infrastructure with
[package-infrastructure.sh](./scripts/package-infrastructure.sh).