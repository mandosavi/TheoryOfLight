---
name: theory-of-light-git
description: >-
  Use this skill whenever committing, pushing, managing branches, creating repos,
  or installing Lean/dev tools for theoryOfLight on this Arch/Omarchy machine.
  Enforces GPG-signed commits on main, SSH-only GitHub pushes, and Omarchy AUR
  packaging conventions.
---

# Repository Git & Environment Workflow (`theoryOfLight`)

## Git Rules
1. **Default branch:** `main` (always keep tracking `origin/main`).
2. **Signed commits only:** Always commit with `git commit -S -m "..."` (configured with GPG key `83DF2A2DF7C868824758DA73F6C606B12CFB019A` in `~/.config/git/config`).
3. **Verify signature after every commit:**
   ```bash
   git log -1 --show-signature
   ```
   Confirm `Good signature` appears before pushing or reporting done.
4. **SSH only for GitHub remotes:**
   - Remote: `origin` → `git@github.com:mandosavi/theoryOfLight.git`.
   - **Never** switch to or push via HTTPS fallback (`gh auth git-credential`, etc.) — the user explicitly prefers SSH.
   - Check `ssh-add -l` before pushing from an agent shell. If no agent socket is available or the key prompts for a passphrase, **stop cleanly** and give the user `git push -u origin main` (or `git push`) to run in their own terminal. Never ask for or handle passphrases.

## Omarchy / Arch Linux Tooling
- Prefer Arch/Omarchy packages over `curl | sh` installers:
  - Lean version manager: `omarchy pkg aur add elan-lean-bin` (prebuilt binary AUR package).
  - Never run `curl ... | sh` installers when a user prefers pacman/Omarchy packaging.
- Pin the exact Lean release in `lean-toolchain` (currently `leanprover/lean4:v4.37.0`) and commit `lake-manifest.json`.
- Keep sandbox boundaries minimal: run static file edits and `grep` sandboxed; only run `lake`, `gpg`, `gh`, or `ssh-add` outside the sandbox (those access `~/.elan`, `~/.gnupg`, or the keyring).

## Licensing Guardrail
- Repository license is **MIT**.
- Keep the Lean 4 core 100% pure and free of **AGPL-3.0** dependencies (e.g., do **not** vendor `pyswisseph` / `PyJHora` / Swiss Ephemeris into the core). If adding an optional Python ephemeris adapter later, use MIT/JPL (`jyotishganit` / Skyfield) outside the Lean trust boundary.
