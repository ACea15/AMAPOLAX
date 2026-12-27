# AGENTS.md — AMAPOLAX (seed)

Read this fully before making changes. It is deliberately small: it holds only what cannot be
recovered later. Everything else gets written down as we learn it (§6).

## 1. Project

Learned hedging policies on top of **VALAX**, an external differentiable pricer in JAX.
One environment (market model → VALAX → P&L accounting), two trainers:

- **pathwise**: backpropagate a risk measure of terminal P&L through the environment;
- **RL**: the same environment with gradients cut, trained by policy gradient.

Goal A: a correct, reproducible codebase. 
Goal B: As a learning exercise in RL, deep hedging and trading — prefer clear from-scratch implementations over library calls, and explain new concepts as you introduce them (§6).

The research question is *what is differentiability worth*. Keep the two trainers comparable at all times; anything that makes them differ in more than one respect destroys the result.

## 2. Hard invariants (true from the first commit)

1. One environment, one accounting module. The RL trainer differs from the pathwise trainer
   **only** by `stop_gradient` on environment outputs. There is a test for this.
2. The sum of step rewards equals terminal P&L exactly. Money is computed in one module only.
3. No look-ahead: changing a path after time `t` must not change any observation or action at
   times ≤ `t`. Tested per feature function.
4. All randomness derives from one root PRNG key. Same config + same seed ⇒ same result.
5. Every run writes an immutable folder: resolved config, git SHA, seeds, metrics.
6. VALAX is a dependency — never edited, never vendored. Reached only through `pricing/protocol.py`.

These need the owner's approval to change. Everything else in this file is provisional.

## 3. How to work

- One milestone at a time (§5). Do not build ahead.
- Anything touching money, time or randomness: write the invariant test first and watch it fail.
- Pure functions, explicit state, `lax.scan` in hot paths, no global RNG, shapes annotated.
- Small commits; fast tests green at every one.
- Keep a slow, obviously-correct reference implementation beside any fast one and test them
  against each other. It is the only ground truth we get for free.
- If a result contradicts what we expected, say so plainly. Never tune until it looks right.

## 4. Ask the owner before

- changing a frozen convention or the evaluation protocol
- weakening, skipping or loosening the tolerance of any test
- adding a dependency
- changing data splits
- committing anything under `data/` or `runs/`

When unsure: stop, state the question and the options, recommend one.

## 5. Milestones

Only the current milestone is defined. Define the next one at the end of the current one, in
`ROADMAP.org`, with explicit exit tests. Do not plan the whole project up front.

**M0 (current) — RL and control from scratch, on problems with known answers.** No finance, no
VALAX. Package skeleton, seeding from one root key, toy environments with analytic optima
(Gaussian bandit, scalar LQR), REINFORCE then PPO written by hand, and a minimal pathwise
trainer on LQR so both paradigms are exercised on one problem whose optimum is known.
Exit: the analytic optima are recovered; PPO matches a third-party implementation on the same
environments; the RL losses have zero gradient w.r.t. environment parameters; the same seed
reproduces. Concept notes land with the code, `control-rl-rosetta` first.

Rough order after that — direction, not specification: VALAX connection through
`pricing/protocol.py` → environment + accounting + delta baseline → pathwise trainer against a
known answer (zero costs ⇒ VALAX delta) → an exact dynamic-programming oracle for the with-costs
case → PPO on the hedging environment → a realistic market model → benchmark under a frozen
protocol → historical data.

## 6. Growing this file and the docs

- Keep this file under ~125 lines. Detail moves into `docs/` with a one-line pointer here.
- Write a rule only once it has been needed twice, or after a bug it would have caught.
- A convention (units, signs, definitions) is written down the first time it is needed, in
  `docs/CONVENTIONS.org`, and frozen from then on.
- A rule that can be checked mechanically must become a test, a lint rule or a hook. Anything
  else is a suggestion, and will eventually be ignored.
- Non-obvious choice → a five-line ADR in `docs/adr/`: context, decision, alternative rejected.
- A concept the owner has not met yet → a note of at most one page in `docs/notes/`: intuition,
  the equation, where it lives in the code, one reference. Link it from the docstring.
- At the end of each milestone: delete what has gone stale here, and promote anything you had to
  be told twice.

Docs are not commentary on the work, they are part of it:

- **Docs guide the code.** Read the relevant note before changing the code it describes.
- **A code change without its doc change is incomplete.** Docs never hand-copy code, so most of
  this is mechanical: a block in `docs/` is a `pymdownx.snippets` include of the real file or a
  `markdown-exec` block importing the public API, and both break in CI when the code moves.
- **Short and correct beats long and complete.** A stale page is worse than a missing one.

How to write one: `docs/writing-docs.org`.

## 7. Where things are written down

Each document has one job. Don't duplicate across them; link instead.

**Root holds steering, `docs/` holds content.** Steering is what a returning human or agent needs
in the first thirty seconds; content is what things mean and why they were decided. The site
builds from `docs/` only, so nothing internal needs excluding from it.

Internal working docs are org and are never published. Anything that becomes a site page is
Markdown, so the literate toolchain (snippets, markdown-exec) works without a conversion layer.

- `ROADMAP.org` — the future. Current milestone in full, the rest as one-liners. **Drains**:
  a closed milestone is deleted from it, never ticked and kept.
- `MILESTONES.org` — the past, chronological, append-only. One entry per milestone, recording
  what landed and, more importantly, what it was verified against and to what tolerance. Not a
  commit log; `git log` is that.
- `docs/adr/` — why a choice was made.
- `docs/notes/` — the concepts, in Markdown. Published, built in CI, promised to be correct.
- `STATUS.org`, at most ten lines: current milestone, what just landed, what is next, what is
  blocked. Read it first, update it before finishing.
- `lab/` — org scratch: derivations, dead ends, logs. **Unmaintained by contract**, dated, not
  built, not linked. Graduates to `docs/` by being **moved, never copied**.

## 8. Unknowns — ask, don't guess

VALAX's API surface and whether it calibrates; CPU or GPU; the source of historical option data.
