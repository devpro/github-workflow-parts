# Contributing

## Run the pipeline locally

[IstarCI](https://github.com/devpro/istarci) runs the GitHub Actions pipeline in Docker before the push.
`istarci add` and `istarci install-hook` set it up for this repository.

### Jobs left to GitHub

`test-qemu-setup` registers an emulator in the kernel, so `.istarci.yml` skips it, as a local run leaves the machine unchanged.
The jobs on `ubuntu-24.04-arm` run arm64 binaries, the tools installed and the `RUN` steps of the images built, which only an arm64 processor executes natively.
IstarCI runs them on an arm64 machine, emulated on an amd64 one with a `qemu-aarch64` registration holding the F flag (from `qemu-user-static`), and skips them with a warning otherwise.

## Write a reusable workflow

A reusable workflow calls the actions of the catalog as `$/actions/...`.
GitHub gives them at the commit of the workflow that the caller pinned, so the workflow does not clone the catalog, and the workspace holds only the caller repository.
A reference that starts with `./` reads the workspace, where an earlier step can write an action, so the CI uses `$/` also for its own calls.

An action that installs or runs a tool turns off the telemetry of that tool.
A setup action writes the setting to `GITHUB_ENV`, so that the later steps of the job also send no usage data.

## Run the static checks

`test/run_static_checks.sh` runs actionlint, shellcheck on the scripts of the composite actions and on the `.sh` files, and the conventions of `test/check_workflow_parts.mjs`.
It needs Node.js and npm, and installs the packages of `test/package-lock.json`.
A part no CI job can exercise is listed in `UNTESTED_PARTS` of that file, with the reason.

## Test a failure case

A step of an action that must fail in a test runs a script next to its `action.yml`, called with `"${GITHUB_ACTION_PATH}/<script>.sh"`.
The test runs that script with `test/expect_failure.sh`, which passes only when the script fails with the expected line in its output.
The test does not call the action with `continue-on-error`, because GitHub then shows a failed step and an error annotation in a passing job.
A test of a download that must fail puts `test/fake_curl.sh` first on the `PATH` as `curl`, and gives the files that it serves in `FAKE_CURL_FILES`.
A script reads the architecture from `RUNNER_ARCH`, so that a test passes only the inputs of the action.

## Check for updates

`scripts/check_updates.sh` lists the pinned GitHub Actions, tools, container images, packages, locked Ruby gems and locked Terraform providers that have a newer stable release upstream.
For a locked gem, it lists only a version that the `Gemfile`, the other gems and Ruby 3.2 allow.
A new version input needs its source in `SOURCES` of that script, which reports it as unknown otherwise.
It holds back a release younger than 7 days, and `MIN_RELEASE_AGE_DAYS` changes this delay.
A release can be compromised with a checksum file that matches it, and such a release is usually found and removed within days.
It does not hold back an image or a release without a date, and says that its release date is unknown, except for a `devprofr` image.
