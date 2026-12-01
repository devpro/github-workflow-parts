# Backlog

## Sonar analysis of Puppet modules counts the RSpec files as code

The SonarCloud quality gate of `github-workflow-parts-puppet-fixture` fails on new coverage (0.0%, 60% needed), in pull request 31.
The only lines to cover are in `spec/classes/fixture_spec.rb`,
because `reusable-puppet-quality.yml` does not mark `spec/` as tests, so Sonar reads the RSpec files as production code.
A coverage report does not fix it: Sonar has no Puppet analyzer, so it never reads the `.pp` manifests,
and rspec-puppet measures catalog resources, not lines.

Two ways to fix it:

- Add a `sonar-exclusions` input to `reusable-puppet-quality.yml`, as in `reusable-node-quality.yml`, with `spec/**` as default.
  Sonar then has no lines to cover, and the coverage condition no longer fails, but it no longer reports code smells in the spec files.
- Add a `tests` input to `actions/sonar/scan` that sets `sonar.tests`,
  and set `spec` as tests and `spec/**` as exclusions in the Puppet workflow.
  Sonar keeps analyzing the spec files as tests, but the change is larger.
