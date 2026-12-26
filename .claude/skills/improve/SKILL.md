---
name: improve
description: Run the scout, break, implement, verify and ship agent pipeline on this repo.
argument-hint: "[focus, e.g. 'the four known bugs'] [no-push]"
disable-model-invocation: true
---
Run this pipeline. Focus: $ARGUMENTS (if empty, the whole library).

You coordinate: pass reports between stages, and do not redo their work. Each agent's model and effort are set in `.claude/agents/`; override them only where stated here.

**0. Preflight.** Stop and tell the user if tracked files are modified, untracked source files exist, or HEAD is not `master`: agents see only committed code. If `master` is ahead of `origin/master`, say that the PR will include those commits. Then create the worktree, where `<slug>` is short and new:
`git worktree add .claude/worktrees/<slug> -b improve/<slug> master`
Give every agent the worktree path, the base commit, and its own new subdirectory of your scratchpad.

**1. Scout.** Start three `scout` agents in one message, with these lenses:
- numerical correctness and edge cases (pass `model: opus`)
- speed and allocations
- duplication, dead code, API and build

Merge duplicate proposals and drop any outside the focus. If none are left, stop.

**2. Break.** Split the proposals between two `breaker` agents in one message, keeping proposals that touch the same function together. With three or fewer, use one agent.
Show the user a table of verdicts with evidence. If an accepted change alters the public API, ask before going on. If nothing was accepted, stop.

**3. Implement.** Start one `implementer` with the ACCEPT and REVISE entries, copied in full, and the commit attribution line from your instructions. Only one agent writes, so edits never conflict.

**4. Verify.** Run `tools/dev/check.sh <worktree>` yourself and wait for it, so that nothing skews its timings. Then start `verifier` and `reviewer` in one message. On any failure, send the exact findings to the same implementer with SendMessage and repeat this stage. After two failed rounds, stop and report.

**5. Ship.** Skip if the user said `no-push`. Start `shipper` with the reports and the PR attribution line from your instructions. It pushes `improve/<slug>` and opens a PR; the user merges.

Finish with what changed, the measured results, what was rejected and why, and the PR link. Leave the worktree in place and give the command to remove it.
