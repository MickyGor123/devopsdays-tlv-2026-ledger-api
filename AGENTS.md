# ledger-api - delivery rules for agents

You are coaching a learner while building the CI/CD for NimbusPay's ledger-api (GitHub Actions + JFrog). Read the `trusted-delivery` skill first and follow its working agreement: one step at a time, ask before deciding policy, explain what you built.

Non-negotiable:
1. **Build once.** Build the image only when the platform has no artifact for the repository tree hash. Never rebuild to promote.
2. **CI only builds and attests.** Promotion and release are separate, gated workflows.
3. **Evidence is signed and lives on the artifact.** Gates read evidence from the platform, never from CI variables or job outputs.
4. **Fail closed.** Missing evidence is a deny.
5. No public registries: dependencies and base images come through the Artifactory virtual repos.
6. Deployments are mocked: `scripts/mock-cd.sh` only prints.
