# Phase 8 — Keyless image signing and build provenance

## What CI does

On a successful push to `main`, after tests, Compose integration, Kind deployment/rollback, SBOM generation, and Trivy scanning:

1. Push the immutable commit-SHA image to GHCR.
2. Resolve the published registry digest.
3. Sign the digest using Cosign keyless signing and GitHub Actions OIDC.
4. Generate a SLSA build-provenance attestation and publish it to the registry.

The image digest, not a mutable tag, is the signed subject. Pull-request workflows do not sign or publish images.

## Required workflow permissions

The image-delivery job receives `packages: write`, `id-token: write`, and `attestations: write`. These permissions are scoped to that job. No long-lived signing private key or PAT is stored in repository secrets.

## Verify a published image

Install Docker, Cosign, and GitHub CLI. Replace the tag with the full SHA tag from a successful main-branch run:

```bash
IMAGE="ghcr.io/darshan-stack/containerflow-api"
TAG="sha-<full-commit-sha>"
docker pull "$IMAGE:$TAG"
DIGEST="$(docker image inspect "$IMAGE:$TAG" --format '{{index .RepoDigests 0}}' | sed 's/.*@//')"
test -n "$DIGEST"
cosign verify "$IMAGE@$DIGEST" \
  --certificate-identity-regexp '^https://github.com/darshan-stack/CI-CD-Pipeline-for-a-Containerized-App/.github/workflows/ci.yml@refs/heads/main$' \
  --certificate-oidc-issuer 'https://token.actions.githubusercontent.com'
gh attestation verify "oci://$IMAGE@$DIGEST" --owner darshan-stack
```

The Cosign identity and issuer constrain verification to the expected GitHub Actions workflow identity. Review the attestation output and confirm the source repository and commit match the release you intend to deploy.

## Security boundaries

- A valid signature proves the image digest was signed by the expected workflow identity; it does not prove the image is safe.
- Provenance provides build-origin information; consumers must verify it and enforce their own policy.
- Keep image tags immutable operationally and deploy by digest in production.
- Registry package visibility and read permissions must be configured for intended consumers.
- This phase does not add admission-controller enforcement. Consider Kyverno or Sigstore policy-controller before production Kubernetes deployment.

## Acceptance criteria

- [ ] Main-branch CI passes all required test and deployment jobs.
- [ ] The immutable image is pushed to GHCR.
- [ ] Cosign signs the exact pushed digest using GitHub OIDC.
- [ ] Build provenance is generated and published.
- [ ] A consumer can verify the signature and provenance using the commands above.
