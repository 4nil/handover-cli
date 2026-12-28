# handover

**A project state layer for AI sessions.**  [中文](README.zh.md)

One `.handover/events.jsonl` per project (append-only source of truth) plus a derived `STATE.md`.
Open a new session in any agent, read ~1800 characters, and know: where things stand, what was decided, **what was explicitly ruled out**, what is still open, and what comes next.

Single-file Python. No dependencies, no database, no embeddings, no cloud. Repo name is `handover-cli`; the command is `handover`.

```
handover add decision "state lives in an append-only event log, not a mutable JSON doc" \
  --why "changing your mind must leave a trace, not overwrite one"
handover brief        # ~1800 chars, paste it into a fresh session
```

---

## The problem is not "memory", it's handover

Three common approaches, none of which solve the real problem:

| Approach | What it delivers | Why it falls short |
|---|---|---|
| Chat archiving + retrieval (store history, recall by keyword) | A pile of relevant fragments | It hands over **material**, not **state**. A human still has to read it and decide |
| A memory layer (extract facts: preferences, background) | A list of "facts" | Wrong level of abstraction. Compression drops **reasons**, and "why we didn't do X" is exactly what you need before deciding |
| Auto-summarization (LLM writes a recap) | A fluent narrative | Keeps what happened, loses rejected options, open questions, and the reasoning behind both |

All three share one blind spot: **nothing holds "task state" as an object.**

So `handover` never touches conversation. It maintains one thing: a state that the next session can act on directly — with **rejections as a first-class section**.

## Three design choices

**1. The event log is the source of truth; the view is derived.**
`events.jsonl` is append-only. `STATE.md` is re-rendered from it every time. Changing your mind doesn't delete the old entry — `--target` marks it superseded, so history stays and the view stays clean.

**2. Six fixed sections, and one of them is "Ruled out".**

```
Goal / Stage / Decided / Ruled out (don't re-propose) / Open / Next
```

The most expensive mistake in a fresh session isn't "not knowing what was done" — it's **re-proposing something that was already rejected**. A rejection without a reason doesn't count as recorded.

**3. Injection happens through files, not APIs.**
No platform memory API, no MCP server, no account. Just a marked block in the project's `AGENTS.md` and a `STATE.md`. Every harness (Claude Code, Codex, Cursor, WorkBuddy, your own agent) can read a file; nobody has to support you first.

## Quickstart

```bash
# 1. install
git clone https://github.com/4nil/handover-cli ~/Projects/handover-cli
cd ~/Projects/handover-cli && ./install.sh          # symlinks to ~/.local/bin/handover

# 2. initialize an existing project
cd ~/your-project
handover init                                   # creates .handover/, STATE.md, adds an AGENTS.md block

# 3. seed a baseline (optional): extract candidates from existing docs, confirm by hand
handover seed --limit 40
handover pending
handover confirm q-20261219-01 q-20261219-03    # promote the good ones, drop the rest

# 4. daily loop: read at start, write at the end
handover brief
handover add decision "…" --why "…" --ref docs/adr-007.md:12
handover add rejection "no iOS in v1" --why "the call-screening API is Android-only; a rewrite isn't worth it"
```

`install.sh` only symlinks — you can also drop the `handover` file into any directory on `PATH`. If you just want the single file, grab `handover` from [Releases](https://github.com/4nil/handover-cli/releases/latest) and `chmod +x` it.

Old projects on this machine don't need one-by-one init:

```bash
handover init --scan ~/Projects           # list candidates (.git / README / package.json …, two levels deep)
handover init --scan ~/Projects --yes     # adopt them all once you've looked
```

It skips `node_modules`, `dist` and friends, skips projects already adopted, and won't create a nested `.handover` inside a child of an adopted project — that's what `--area` is for; run `handover init <path>` explicitly if it really is independent.

## Let an agent install it

The quickstart above is for humans. If you'd rather hand the job to an agent that can run commands (Claude Code, Codex, Cursor, WorkBuddy, your own script), paste this:

```
Install handover and initialize it in the current project:

1. git clone https://github.com/4nil/handover-cli ~/Projects/handover-cli
2. cd ~/Projects/handover-cli && ./install.sh
3. handover --version        # should print handover 0.4.0
4. handover skill install --dir <this harness's skills root>
5. handover init && handover doctor

Then show me the full output of doctor. After that, write the baseline from our
conversation: one goal, one stage, and at least one rejection (why some approach
was ruled out).
```

Three notes:

- `<skills root>` must be a concrete value — the agent cannot guess your directory conventions (the repo URL is already filled in).
- Step 4 is for the **next** session; skill installs take effect only in a fresh session. The current one can stop at step 3.
- If the agent can chat but not run commands, have it print the two lines inside `install.sh` (`mkdir -p` + `ln -sf`) so you can run them yourself.

Once installed, the agent follows [skill/SKILL.md](skill/SKILL.md): `handover brief` at the start, one `decision` / `rejection` / `open` at the end.

## Supported harnesses

The state lives once; harnesses differ only in where they look for it.

- **Skill** (how the agent drives the CLI): installed into each `skills/` dir by `handover skill install --auto`.
- **Anchor** (how the agent notices it at start): a one-line pointer, written only for tools that do not read `AGENTS.md`.

| harness | skill dir | project anchor |
|---|---|---|
| Claude Code | `~/.claude/skills` | `CLAUDE.md` |
| OpenAI Codex CLI | `~/.codex/skills` | `AGENTS.md` (native) |
| Doubao Work / generic agents | `~/.agents/skills` | `AGENTS.md` (native) |
| WorkBuddy | `~/.workbuddy/skills` | `AGENTS.md` (native) |
| Gemini CLI | `~/.gemini/skills` | `GEMINI.md` |
| Continue | `~/.continue/skills` | `.continue/rules/handover.md` |
| OpenCode | `~/.config/opencode/skills` | `AGENTS.md` (native) |
| Trae | `~/.trae/skills` | `.trae/rules/project_rules.md` |
| CodeBuddy | `~/.codebuddy/skills` | `.codebuddy/rules/handover.md` |
| GitHub Copilot | — | `.github/copilot-instructions.md` |
| Cursor | — | `.cursor/rules/handover.mdc` |
| Windsurf | — | `.windsurf/rules/handover.md` |
| Cline / Roo Code | — | `.clinerules/handover.md` / `.roo/rules/handover.md` |
| Aider | — | `CONVENTIONS.md` |
| Zed | — | `.rules` |

```bash
handover harness                 # matrix + what is installed here
handover skill install --auto    # install the skill everywhere it fits
handover link --auto             # write anchors in this project (idempotent)
```

Anchors carry no state — just "state is in the `AGENTS.md` handover block, run `handover brief` first". No second copy to maintain.

## Commands

| Command | Purpose |
|---|---|
| `handover init [dir]` | Create `.handover/`, `STATE.md`, and the `AGENTS.md` block (`--dry-run` to preview) |
| `handover init --scan <root> [--yes]` | Adopt existing projects on this machine: skips adopted ones and nested children of an adopted parent |
| `handover add <kind> <text>` | Append an event; options `--why --ref file:line --area --target --pin` |
| `handover where` | Which project am I in (lists every project if unresolved) |
| `handover brief` | Start-of-session read, ≤1800 chars (`--area X` for a sub-project, `--chain` to include parent repos) |
| `handover overview` | One line per project (only when the user asks for all projects) |
| `handover render` | Rewrite `STATE.md` and the `AGENTS.md` block |
| `handover list [--kind k] [--all] [--area X]` | List events |
| `handover show <id>` | Full text and provenance for one event |
| `handover supersede <id> --why "…"` | Retire an event without deleting history |
| `handover pending` / `confirm` / `drop` | Move candidates through their lifecycle |
| `handover seed [--days N] [--limit N] [--with-daily]` | Extract candidates from existing markdown (heuristic; cold start only) |
| `handover migrate [dir]` | Move a legacy `.memo/` to `.handover/`, rewrite markers, re-render |
| `handover doctor` | Self-check: directory, empty shell, staleness, distribution, missing provenance |
| `handover skill print\|install [--dir]` | Print or install the agent contract (`SKILL.md`) |

Every subcommand also accepts `-C <path>` (same as `cd` first) — handy when the working directory is not the project. `HANDOVER_ROOT` pins the project root, `HANDOVER_PROJECTS` sets where the project scan looks (default `~/Projects`).

## Event model

```json
{"id": "d-20261219-03", "ts": "2026-12-19T15:45:48", "kind": "decision",
 "text": "all four inbound dialplan entries moved to the direct 9093 bridge, verified end to end",
 "why": "tenant isolation held, recording name == callId; replaces the earlier AMI bridge plan",
 "ref": {"file": "docs/migration-9093.md", "line": 1},
 "pin": true, "area": "", "supersedes": "q-20261218-05"}
```

Seven kinds:

| kind | prefix | answers |
|---|---|---|
| `goal` | `g` | What is this project actually for |
| `stage` | `s` | What stage are we in |
| `decision` | `d` | What approach was chosen |
| `rejection` | `x` | **What we explicitly won't do** (most important) |
| `open` | `q` | What is still unresolved |
| `next` | `n` | What happens next |
| `fact` | `f` | Background that shapes judgment (not a to-do) |

`pin: true` marks a *cornerstone*: never trimmed by the render budget, always first in its section. Reserve it for decisions whose absence would make the next person do the wrong thing.

`area` names a sub-project, for repositories holding many sibling projects. See [docs/multi-project.md](docs/multi-project.md).

## Render policy

`STATE.md` is the full view (≤3800 chars). `handover brief` is the start-of-session read (≤1800 chars). When over budget, trimming proceeds:

```
fact → next → rejection → decision → open      (open is trimmed last; pinned items never)
```

Every section first keeps two items (breadth), then drops to one; the number of trimmed items is stated at the end. Why this order, and why `STATE.md` is **not** `@import`-ed into `CLAUDE.md`, is in [docs/render-policy.md](docs/render-policy.md).

## Repositories with many sub-projects

```
studio/
├── .handover/       ← one at the top; factory-level decisions live here
├── game-a/          ← sub-project, with its own STATUS.md
├── game-b/
└── ...
```

```bash
handover add stage "P2 passed, art not wired yet" --area game-a
handover brief                     # factory state + index of active sub-projects
handover brief --area game-a       # factory state + that one project
```

The threshold: give a sub-project its own `handover init` only when it **has its own recipient, its own release cadence, and its own rejections**. Otherwise it's an `--area`.

## Making the agent actually write

A tool can offer the ability to write; it can't create the moment. `handover`'s answer is a **closing ritual**: at the end of each round the agent decides whether it produced a decision, a rejection, or an open question, and writes one line if so. The human only says "don't bother recording that".

The full contract — what to read first, when to write, how to write `why` — is in [skill/SKILL.md](skill/SKILL.md):

```bash
handover skill install --dir ~/.claude/skills    # or ~/.agents/skills, ~/.workbuddy/skills
handover skill print                             # just look at it
```

## Non-goals

- **No conversation archiving, no full-text search, no embeddings.** That's a different product.
- **No promise of "understanding you better".** Only a promise of portability: switch harnesses and keep going.
- **No code execution, no task scheduling.** It's a state layer, not an execution layer.
- **No replacement for `README` / `MEMORY.md` / design docs.** Those are the sources of truth; `handover` records current state, open questions and rejections.
- **Not tied to a code repo.** Any project with a goal, a stage and real trade-offs works: a product, a research thread, a renovation, a job search. No git required, no software project required.

`seed` is the only heuristic component, and it is **cold-start scaffolding**: regex extraction from prose will misjudge, so every candidate needs human confirmation.

## Known limitations

- Older events may carry a date-only `ts` (no time); same-day ordering then falls back to the id suffix.
- No `rename-area` / `archive`; rewriting those means editing JSONL by hand.
- `show` doesn't filter by area.
- Trimming treats append order as chronological order; bulk-loading a historical baseline can break that.

Full list in [docs/known-issues.md](docs/known-issues.md).

## Layout

```
handover             single-file CLI (Python 3.10+, stdlib only)
STATE.md             this repo's own state (rendered by handover; don't hand-edit)
.handover/           this repo's own event log (append-only source of truth, committed as a live example)
skill/SKILL.md       the agent contract, installed by `handover skill install`
docs/                design reasoning and implementation notes
examples/demo/       a runnable demo project (fictional data)
test/smoke.sh        smoke test, runs in a temp dir, no dependencies
install.sh           symlink into ~/.local/bin
```

```bash
./test/smoke.sh      # 21 checks, all in mktemp, never touches your projects
```

## License

MIT — see [LICENSE](LICENSE).

中文说明见 [README.zh.md](README.zh.md)。
