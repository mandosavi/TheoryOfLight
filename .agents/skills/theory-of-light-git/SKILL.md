---
name: theory-of-light-git
description: >-
  Use this skill whenever committing, pushing, managing branches, or installing
  Lean/dev tools for TheoryOfLight. Enforces Conventional Commits, GPG-signed
  commits on main, SSH-only GitHub pushes, pinned Lean toolchains, and the
  Apache-2.0 / zero-AGPL licensing guardrail.
---

# Repository Git & Tooling Workflow (`TheoryOfLight`)

## Git Rules
1. **Default branch:** `main` (tracking `origin/main`).
2. **Conventional Commits required:** Start every commit message with a standard type prefix (`feat:`, `fix:`, `docs:`, `style:`, `refactor:`, `perf:`, `test:`, `build:`, `ci:`, `chore:`, `revert:`), optional scope (e.g., `feat(lineages): ...`), and optional `!` for breaking changes. Enforced by `.githooks/commit-msg`.
3. **Signed commits:** Commit with `git commit -S -m "..."` using the contributor's configured GPG key (see `~/.config/git/config` or `~/.gitconfig`).
4. **Verify signature after committing:**
   ```bash
   git log -1 --show-signature
   ```
   Confirm `Good signature` appears before pushing or reporting done.
5. **SSH remotes:**
   - Default remote: `origin` → `git@github.com:mandosavi/TheoryOfLight.git`.
   - Do **not** switch the remote to HTTPS or use HTTPS credential fallbacks without explicit maintainer approval.
   - Check `ssh-add -l` before pushing from an automated shell. If no agent socket is available or a key requires a passphrase, stop cleanly and ask the contributor to run `git push` in their own terminal. Never ask for or handle passphrases.

## Tooling & Hooks
- Enable the version-controlled hooks once per clone: `git config core.hooksPath .githooks`.
- Prefer system package managers over `curl | sh` installers when available (e.g., on Arch Linux: `yay -S elan-lean-bin`; otherwise follow the official `elan` installation docs).
- Pin the exact Lean release in `lean-toolchain` (currently `leanprover/lean4:v4.37.0`) and commit `lake-manifest.json`.
- If running inside a sandboxed environment, keep edits/checks sandboxed and elevate only commands that need `~/.elan`, `~/.gnupg`, or the SSH agent keyring (`lake`, `gpg`, `gh`, `ssh-add`).

## Licensing Guardrail
- Repository license is **Apache-2.0** (with `NOTICE` attributing `theory_of_light (lightctl) contributors`).
- Keep the Lean 4 core 100% pure and free of **AGPL-3.0** dependencies (do **not** vendor `pyswisseph`, `PyJHora`, `flatlib`, or Swiss Ephemeris into the core). Optional Python ephemeris adapters live outside the Lean trust boundary using MIT/public-domain stacks (e.g., Skyfield + NASA JPL DE421).
