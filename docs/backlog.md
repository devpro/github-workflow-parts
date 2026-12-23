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

## Sonar analysis of Node.js projects counts the test files as code

`actions/sonar/scan` does not set `sonar.tests`, so Sonar reads a file such as `record.test.js` as production code.
In a project without `sonar-project.properties`, the lines of the test files are then lines to cover.
They lower the coverage when the lcov report leaves them out, as most test runners do by default.
The Node fixture avoids it, because its report also contains the test file.

The `tests` input of the previous section can fix it too, with one difference.
Node.js tests are often in the same folders as the code, so the action must also set `sonar.test.inclusions`, for example to `**/*.test.*`,
and exclude the same files from the sources.
Until then, a project can set these properties in its `sonar-project.properties`.
