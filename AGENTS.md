# github-workflow-parts: agent context

GitHub workflow actions and reusable workflows.

Linux or WSL2, Docker and `bash`.

## Working rules

- **Every command runs in the foreground, and the agent waits for it.**
  No background commands, no subagents, no forks, no parallel tasks, even for a long commands.
- Headers stay: short documentation still has sections.
- Linters for YAML and Markdown are never run by an agent.
  `neatmd` is a formatter, not a linter;
  run `node ../neatmd/bin/cli.js --check <files>` to check any potential fix in a Markdown file.
- If install, the IstarCI daemon runs the pipeline on every commit by itself, so an agent never starts a run with `istarci run`.
  `istarci wait` waits for the run of `HEAD` and prints the log of each job that failed, and the `pre-push` hook gates a push on it.
- Commit only when asked, and **never push**.
  Shell scripts are `snake_case` and committed with the executable bit (`git update-index --chmod=+x`).
  Only create a branch if a commit is requested and the current checkout is on main; create a feature branch if and only if in that case.
  Never mention the agent name (Claude for example) in a commit.
  Commit first line should be short and summarize the change, followed by an empty line and then the detailed description of the changes.
- Documentation is as short as possible.

## Writing style

Applies to Markdown, code comments, commit messages and prose in scripts.

- **A comment says why, not what, and the why is timeless.**
- **Natural, simple English, in the style of ASD-STE100.**
  Short sentences in the active voice, with common words.
  Applies also to input descriptions and to messages.
- **A code comment starts with a verb and lower case, without a dot at the end if a single sentence.**
  "sets X for Y", "uses X, because Y", "does X, so that Y".
  Not "Read by X as Y, the Z being W".
- **One thought per line.**
  Every sentence starts on its own line.
  A sentence that would pass 180 characters is cut where a reader would take a breath,
  at a comma or before a "so", an "and" or a "which", and never inside a phrase.
- **No em dash, no en dash.**
  A colon, a comma, or a full stop.
- **No second person.**
  "The working tree", not "your working tree"; `<token>`, not `<your-token>`.

The root `README.md` stays as short as possible.
Shared content lives in `docs/` and is linked, never copied.
Contributor-facing material lives in `CONTRIBUTING.md` at the repository root.
