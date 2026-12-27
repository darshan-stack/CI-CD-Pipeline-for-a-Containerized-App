# Phase 2 — Image security and registry delivery

## Goal

Extend the validated application pipeline into a controlled container-image release process.

## Delivery sequence

1. The existing CI test job runs linting, compilation, and unit tests.
2. The existing container integration job builds the Compose stack and verifies API/PostgreSQL readiness and the API's non-root UID.
3. The image-delivery job builds an image tagged with the full Git commit SHA.
4. Syft (through Anchore SBOM Action) creates an SPDX JSON software bill of materials.
5. Trivy scans OS packages and application libraries.
6. Only after the scan passes, a push to `main` can authenticate with the built-in `GITHUB_TOKEN` and publish to GHCR.

## Image naming

```text
ghcr.io/darshan-stack/containerflow-api:sha-<full-commit-sha>
```

The SHA tag identifies the exact source revision. We deliberately do not publish a mutable `latest` tag.

## Security gate

The current policy fails the image-delivery job for fixable or unfixable HIGH and CRITICAL findings reported by Trivy's vulnerability scanner, except findings Trivy classifies as unfixed (because `ignore-unfixed` is enabled). The scan covers operating-system and language-library packages.

This is an initial release gate, not a claim that an image is vulnerability-free. Review findings, update base images and dependencies, and document any narrowly justified exception rather than suppressing findings broadly.

## Registry permissions

The workflow requests `packages: write` only for the image-delivery job. It uses the short-lived repository-provided `GITHUB_TOKEN`; no personal access token is stored in repository secrets.

Publishing is conditional on a push event to `main`. Pull requests still build, generate an SBOM, and scan, but cannot publish an image.

The first successful publication may create the GHCR package. Check the package visibility in GitHub after the first push. Do not place production secrets in this workflow.

## Acceptance criteria

- [ ] The image builds after test and Compose integration jobs pass.
- [ ] The SBOM action produces an SPDX JSON artifact for the exact built image.
- [ ] Trivy scans OS and application-library vulnerabilities.
- [ ] A HIGH or CRITICAL finding causes the image-delivery job to fail.
- [ ] Pull requests do not publish to GHCR.
- [ ] A successful push to `main` publishes a tag containing the full commit SHA.
- [ ] The image can be pulled from GHCR and its labels identify the source revision.

## Manual verification

After a successful main-branch publication, run:

```bash
docker pull ghcr.io/darshan-stack/containerflow-api:sha-<full-commit-sha>
docker image inspect ghcr.io/darshan-stack/containerflow-api:sha-<full-commit-sha>
```

Replace the placeholder with the full SHA shown in the successful GitHub Actions run.

## Design trade-offs

- **Why GHCR?** It integrates with GitHub permissions and avoids a separate registry account for this learning project.
- **Why scan before publishing?** A failing security gate must prevent registry publication.
- **Why SHA tags?** They make deployments reproducible and support rollback to a known source revision.
- **Why SBOM?** It records the packages contained in the image, supporting vulnerability triage and software-supply-chain review.
