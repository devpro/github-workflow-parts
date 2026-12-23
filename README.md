# GitHub workflow parts

[![CI](https://github.com/devpro/github-workflow-parts/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/devpro/github-workflow-parts/actions/workflows/ci.yml)

GitHub workflow components for code repositories.

> [!IMPORTANT]
> Keep pipelines **safe** and **DRY**!

## Reusable workflows

> [!TIP]
> Rather than copying and pasting from one workflow to another, you can make workflows reusable.  
> Source: [Reusing workflow configurations](https://docs.github.com/en/actions/concepts/workflows-and-actions/reusing-workflow-configurations)

Containers:

- [Publish an image](.github/workflows/reusable-container-publication.yml)
- [Scan an image](.github/workflows/reusable-container-scan.yml)

.NET:

- [Ensure the quality of the code](.github/workflows/reusable-dotnet-quality.yml)
- [Ensure the quality of .NET Framework code on Windows](.github/workflows/reusable-dotnet-framework-quality.yml)

Git:

- [Tell what changed, the version and the branch slug, for the jobs that follow, and optionally scan for secrets, review the dependencies and grade with Scorecard](.github/workflows/reusable-git-check.yml)

GitHub Pages:

- [Build a site and deploy it](.github/workflows/reusable-pages-deployment.yml)

Helm:

- [Publish the new chart versions as GitHub releases and a chart repository on GitHub Pages](.github/workflows/reusable-helm-publication.yml)

IstarCI:

- [Show on a commit or a pull request the local run that IstarCI attests](.github/workflows/reusable-istarci-attestation.yml)

Markup (Markdown, YAML, shell scripts, GitHub workflows and actions):

- [Ensure the quality of the content](.github/workflows/reusable-markup-lint.yml)

Node.js:

- [Lint, build, test and analyze the code](.github/workflows/reusable-node-quality.yml)
- [Publish a package to npmjs.org or GitHub Packages](.github/workflows/reusable-npm-publication.yml)

Puppet:

- [Check a module, apply its examples and scan its gems](.github/workflows/reusable-puppet-quality.yml)
- [Release each new version of a module as a GitHub release, with its package, sha256 and attested provenance](.github/workflows/reusable-puppet-publication.yml)

Terraform:

- [Deploy or destroy an environment](.github/workflows/reusable-terraform-deployment.yml)
- [Ensure the quality of the infrastructure code](.github/workflows/reusable-terraform-quality.yml)

## Composite actions

> [!TIP]
> Composite actions allow you to collect a series of workflow job steps into a single action which you can then run as a single job step in multiple workflows. 
> Source: [Creating a composite action](https://docs.github.com/en/actions/tutorials/create-actions/create-a-composite-action)

Containers:

- [Build and push an image for one or more Linux platforms, or for Windows](actions/container/build-push/action.yml)
- [Sign an image with Cosign](actions/cosign/sign/action.yml)
- [Scan a Windows image with Grype](actions/grype/scan/action.yml)
- [Setup QEMU to build images for other platforms](actions/qemu/setup/action.yml)
- [Scan an image, a directory or licenses with Trivy](actions/trivy/scan/action.yml)
- [Setup Trivy](actions/trivy/setup/action.yml)

.NET:

- [Build, test the code and analyze it with Sonar](actions/dotnet/build-test-sonar/action.yml)
- [Build and test the code](actions/dotnet/build-test/action.yml)
- [Build and test .NET Framework code on Windows](actions/dotnet-framework/build-test/action.yml)
- [Install the SDK, lint the code and restore NuGet packages](actions/dotnet/install-lint-restore/action.yml)
- [Package the projects and push them to a NuGet registry](actions/dotnet/pack-push/action.yml)

Git:

- [Tell whether a commit changes some paths](actions/git/check-changes/action.yml)

GitHub:

- [Publish files as an immutable GitHub release, one time for each tag](actions/github-release/publish/action.yml)

Go:

- [Lint the code with the Go toolchain](actions/go/lint/action.yml)
- [Scan the code with govulncheck](actions/govulncheck/scan/action.yml)
- [Setup GoReleaser](actions/goreleaser/setup/action.yml)

Helm:

- [Setup Helm](actions/helm/setup/action.yml)
- [Setup chart-releaser](actions/chart-releaser/setup/action.yml)
- [Setup chart-testing](actions/chart-testing/setup/action.yml)
- [Setup helm-repo-html](actions/helm-repo-html/setup/action.yml)
- [Setup helm-unittest](actions/helm-unittest/setup/action.yml)
- [Setup kube-linter](actions/kube-linter/setup/action.yml)
- [Setup kubeconform](actions/kubeconform/setup/action.yml)

IstarCI:

- [Verify the attestation of a local run and show its detail](actions/istarci/verify-attestation/action.yml)

Kubernetes:

- [Setup kind and kubectl](actions/kind/setup/action.yml)

License compliance:

- [Analyze the dependencies with FOSSA](actions/fossa/analyze/action.yml)
- [Scan the licenses with Trivy, using `scan-type: license`](actions/trivy/scan/action.yml)

MongoDB:

- [Add the runner IP address to the Atlas access list](actions/mongodb-atlas/add-runner-ip/action.yml)
- [Start a server in the pipeline](actions/mongodb/start/action.yml)

Node.js:

- [Publish a package unless its version already is](actions/npm/publish/action.yml)
- [Install the Playwright browsers](actions/playwright/install/action.yml)
- [Setup pnpm](actions/pnpm/setup/action.yml)

Puppet:

- [Check a module with voxpupuli-test](actions/puppet/check/action.yml)
- [Apply the examples of a module two times, to verify it is idempotent](actions/puppet/apply/action.yml)
- [Build the package of a module and its sha256](actions/puppet/package/action.yml)

Ruby:

- [Setup Bundler and install the gems of a lock file with checksums](actions/bundler/setup/action.yml)

Search engines:

- [Submit the pages of a sitemap to IndexNow](actions/indexnow/submit/action.yml)

Code scanning:

- [Setup CodeQL](actions/codeql/setup/action.yml)
- [Setup Opengrep](actions/opengrep/setup/action.yml)
- [Check the security practices with OpenSSF Scorecard](actions/scorecard/check/action.yml)
- [Scan the commits for secrets with gitleaks](actions/gitleaks/scan/action.yml)

Sonar:

- [Analyze the code of a project other than .NET](actions/sonar/scan/action.yml)

SBOM:

- [Generate a SBOM with Syft](actions/syft/generate-sbom/action.yml)

Task:

- [Setup Task](actions/task/setup/action.yml)

Terraform:

- [Setup Terraform](actions/terraform/setup/action.yml)
- [Setup TFLint](actions/tflint/setup/action.yml)

> [!NOTE]
> These composite actions download official release binaries directly (with SHA256 checksum verification) instead of relying on third-party marketplace actions, reducing supply-chain exposure.
> Linux runners only (for example `ubuntu-latest`).
