# AGENTS.md

## Scope

Modular NixOS flake using `flake-parts` and `import-tree` for dendritic auto-import of `modules/`.

- Hosts: `desktop`, `fx506hm`, `wsl-nixos`
- Users: `antonio`, `mama`
- Main configuration entry point: `flake.nix`

This file defines the working rules for agents modifying this repository. Prefer small, reviewable changes and preserve the existing architecture unless the user explicitly asks to change it.

## Architecture

- `flake.nix` uses `inputs.import-tree ./modules` to discover eligible `.nix` files under `modules/`.
- `modules/features/*.nix` contains flake-parts modules that register `flake.nixosModules.<name>`.
- `modules/hosts/<host>/` contains host-specific configuration.
- `modules/hosts/<host>/_users/` contains Home Manager fragments for users on that host.
- A leading `_` prefix means a file or directory is intentionally excluded from `import-tree` auto-import (helpers and per-user fragments).
- Host configuration imports reusable features through `self.nixosModules.<name>`.

Before editing, inspect the relevant files and imports. Do not infer the contents or conventions of a host from another host without checking.

## Operating principles

1. Make the smallest change that fully satisfies the request.
2. Follow the repository's existing structure and naming conventions.
3. Prefer declarative Nix options over imperative scripts or activation-time mutations.
4. Do not introduce a new abstraction, input, overlay, or module layer for a one-off change unless it provides a clear benefit.
5. Keep unrelated changes out of the same edit and commit.
6. Explain material trade-offs and report validation failures accurately; never hide or work around an error without explaining it.
7. Do not assume a package, option, service, or module exists. Verify it using the reference tools described below.

## Safety gates

- **Never** run `nixos-rebuild switch` or `nixos-rebuild boot` without explicit user confirmation for that exact activation.
- You may run read-only inspection and validation commands, including `nix flake check`, `nix eval`, and `nixos-rebuild build`, autonomously when relevant.
- Prefer `nixos-rebuild build` without `sudo`; building does not activate the configuration.
- **Never** edit `flake.lock` by hand. Use Nix commands for lock-file changes.
- **Never** delete repository files, change large directory structures, or run destructive cleanup without explicit confirmation.
- Do not run garbage collection that deletes old generations, wipe profile history, or remove store paths without explicit confirmation.
- For implementation tasks completed through the workflow in this file, commit the validated requested changes when the workflow calls for it. Never commit review-only work, failed builds, or unrelated user changes. Inspect `git diff --cached` before committing.
- If a task requires a secret value, stop and ask the user to handle it through the approved secure process. Never ask them to paste private keys or credentials into chat.
- Treat every `.readignore` pattern as a hard access boundary. Do not read, search, print, copy, edit, or otherwise access matching files.

## Isolated task workflow (Git worktrees, verification, and review)

Use an isolated Git worktree for every non-trivial implementation task. This keeps the user's active checkout, unrelated edits, and parallel work sessions separate. Read-only questions, inspections, and reports do not need a worktree.

A task is non-trivial if it changes NixOS/Home Manager configuration, packages, custom package expressions, flake inputs, module wiring, scripts, or multiple files. For a genuinely tiny one-file correction, use a worktree whenever there is any risk of overlapping with ongoing work.

### Workflow overview

```mermaid
flowchart TD
    E([User request, specification, logs, or goal]) --> IW[Create isolated worktree and task branch]
    IW --> RR[Read repository rulebook, skills, and hooks]
    RR --> IM[Inspect architecture and establish a baseline]
    IM --> ED[Implement the smallest scoped change]
    ED --> BV[Format, evaluate, lint, test, and build]
    BV --> CG{All relevant checks pass?}
    CG -->|No: diagnose evidence and fix the cause| ED
    CG -->|Blocked or ambiguous: stop and report| RPT[Report blocker and evidence]
    CG -->|Yes| RV[Review scoped diff and commit]
    RV --> PR[Push task branch and open PR when supported]
    PR --> HR[Human reviews and merges; agent never merges]
    HR --> CL[Verify merge, clean up task worktree and local branch]
    CL --> LE[Propose reusable lessons for AGENTS.md]
```

### 1. Preflight and protect the user's checkout

Before creating a worktree, inspect the repository state:

```bash
git rev-parse --show-toplevel
git status --short --branch
git branch --show-current
git log -1 --oneline
git worktree list
```

- Identify the intended base branch from the repository's current branch and remote configuration. Do not guess the default branch name.
- Base the task branch on the current `HEAD`, unless the user or repository workflow specifies another base.
- Never switch branches in, stash, reset, clean, or otherwise alter the user's active checkout to make room for the task.
- Leave all pre-existing staged, unstaged, and untracked user changes untouched. A new worktree starts from committed `HEAD` and does not include uncommitted changes from the original checkout. If the task depends on those changes, stop and ask how the user wants them brought into the task branch; do not copy, stash, or commit them automatically.
- Check that the proposed worktree path and branch name do not already exist. Never reuse another task's worktree or branch.
- Use a short descriptive slug and a dedicated branch, for example `agent/fix-desktop-audio`.

### 2. Create and use the worktree

Keep worktrees under `.worktrees/` at the repository root. Ensure `.worktrees/` is ignored by Git before creating one. Add only the `.worktrees/` entry to `.gitignore` if needed; preserve any existing rules and user edits. Verify with `git check-ignore -v .worktrees/`.

Example, after checking that neither path nor branch exists:

```bash
mkdir -p .worktrees
git worktree add -b agent/<task-slug> .worktrees/<task-slug> HEAD
cd .worktrees/<task-slug>
```

- Run all task edits, formatting, Nix evaluation, builds, tests, and commits from the task worktree, not the original checkout.
- The task branch must contain only changes relevant to the requested task. Do not stage or commit changes from another worktree or the original checkout.
- For a new file used by a flake, stage that exact file before evaluation/building because Git-backed flakes can omit untracked files. Do not stage unrelated files.
- If a worktree creation fails, inspect the exact Git error. Do not force-create it, overwrite an existing directory, or delete an existing branch to make it work.
- If a task is explicitly assigned to an existing branch or worktree, follow that instruction after verifying its state; do not create a competing branch automatically.

### 3. Parallel sessions and remote sandboxes

- Parallel tasks must use separate worktrees and separate task branches. Do not let two agents edit the same worktree concurrently.
- Coordinate shared files such as `flake.nix`, `flake.lock`, shared feature modules, and `.gitignore`. If two tasks need the same shared file, serialize those edits or split ownership explicitly.
- Do not merge parallel task branches into one another without reviewing their diffs and validating the combined result.
- A VPS or other remote sandbox is optional and may be used only when it is already available and authorized. Use a separate clone/worktree there; never assume that the remote environment has the same Nix settings, cache access, architecture, or credentials.
- Never copy SOPS payloads, age keys, SSH private keys, tokens, credentials, or any `.readignore`-protected file into a worktree, container, VPS, artifact, or log. The secrets policy below applies equally to local and remote sandboxes.

### 4. Read the repository rulebook before editing

From the task worktree, read the applicable instructions before making changes:

- `AGENTS.md` and any more specific nested `AGENTS.md` files that apply to the target paths;
- `CLAUDE.md` when present and applicable;
- repository-specific skills or documented contributor workflows;
- relevant Git hooks and project scripts, without bypassing them.

Treat the most specific applicable repository instructions as additional constraints, provided they do not conflict with this file's safety rules. Do not read files covered by `.readignore`. Do not disable hooks or use `--no-verify` to get a commit through; diagnose and fix hook failures or report why they cannot be resolved.

### 5. Establish scope and a baseline

- Inspect the target files, module imports, host/user ownership, and recent relevant history before changing anything.
- Record the initial `git status --short`, existing warnings, and the relevant baseline validation output when practical. Distinguish warnings already present on the base branch from warnings introduced by the task.
- Identify exactly which hosts and users are affected by shared modules, package definitions, or flake input changes.
- Write down the checks that are appropriate for the change before editing. Do not run unrelated application test suites or introduce tools such as Testcontainers, Chrome, Lighthouse, or CI services into this NixOS repository unless the repository actually contains a relevant application or test target that uses them.

### 6. Build and verification loop

Work in small, reviewable steps. After each coherent change:

1. Format only the files touched, using the repository's configured formatter.
2. Run `git diff --check` and inspect the diff for accidental changes.
3. Run relevant lint/static checks (`statix`, `deadnix`, or repository-provided checks) when installed or configured.
4. Evaluate and build the affected output or host without activating it.
5. Fix failures only when the error provides actionable evidence; then rerun the failing check and the relevant regression checks.

Use this NixOS-oriented validation matrix:

| Change | Minimum relevant validation |
|---|---|
| Formatting-only change | Formatter plus `git diff --check` |
| One package list or user-level option | Evaluate/build the affected host |
| NixOS option, service, or system configuration | Build every affected host |
| Shared feature module or module wiring | `nix flake check` plus builds of every host that imports it |
| Flake input or `flake.lock` update | `nix flake check` plus builds of affected hosts |
| Custom package/hash update | Build the exact package output, plus relevant flake checks if package wiring changed |
| Warning/deprecation migration | Re-evaluate the warning source and build every affected host; confirm the original warning is gone |

- Use the repository's own checks and scripts where they exist. Run `nix flake check` when the matrix calls for it; do not treat it as a substitute for building the affected host.
- If the repository defines a `gh-signoff` command, release gate, or equivalent sign-off check, inspect its documented purpose and run it when required by that repository workflow. Do not assume the command exists, install it automatically, or treat a guessed command as a required check.
- Use headless browser, Lighthouse, Testcontainers, or release-test suites only if they are genuinely part of the target project's test contract. They are not routine checks for declarative NixOS modules.
- Never run `nixos-rebuild switch`, `nixos-rebuild boot`, `nix-collect-garbage`, or profile/store cleanup as part of this verification loop without the explicit approval required by the safety gates.
- Do not retry blindly. If the same failure repeats, the error is external/non-actionable, a required reference service is unavailable, or a proposed fix would change behavior beyond the request, stop and report the exact evidence and blocker.
- Do not claim that checks passed if they were skipped, timed out, or could not run. State the exact command and outcome.

### 7. Review, commit, and pull request

When all relevant checks pass:

```bash
git status --short
git diff --check
git diff --stat
git diff
git diff --cached
```

- Review the complete scoped diff, including staged and unstaged changes. Confirm that no secrets, generated files, unrelated edits, or accidental lock-file changes are included.
- Stage only files belonging to the task, using explicit paths. Do not use `git add *` or stage the entire repository as a shortcut.
- Commit validated implementation changes on the task branch with a clear Conventional Commit message when appropriate. Never commit failed builds, review-only analysis, or unrelated user changes.
- When a PR-capable remote is configured and the GitHub CLI (`gh`) is available and authenticated, this workflow authorizes pushing the task branch and opening a PR after successful validation. Push only the task branch; never force-push, rewrite the base branch, approve, or merge the PR.
- The PR should include the problem, implementation summary, affected hosts/users, validation commands and exact outcomes, remaining warnings, risks, and any activation steps the user must perform.
- Include a preview URL only when an actual CI/deployment system generated one and it is safe to share. Do not invent a preview link or deploy/activate a NixOS system to manufacture one.
- If no remote, `gh`, or authentication is available, leave the validated local branch and commit intact and provide a PR-ready summary. Do not claim a PR was opened or a branch was pushed.
- Human review and merge are required. The agent must never merge its own PR or bypass required review/status checks.

### 8. Cleanup after merge

The user-requested worktree workflow authorizes cleanup of the task worktree and its local task branch only after the PR is confirmed merged (or the user explicitly asks to discard the task). This is a narrow exception for artifacts created by this workflow; it does not authorize deleting repository files, other worktrees, remote branches, generations, or Nix store paths.

Before cleanup:

1. Confirm the PR is merged, not merely closed or approved. If PR status cannot be verified, keep the worktree and branch.
2. Confirm the task worktree has no uncommitted or untracked changes and that its branch is fully merged into the intended base.
3. Confirm the worktree path and branch are the exact ones created for this task.
4. Remove only that clean worktree and delete only its merged local branch, without force flags:

   ```bash
   git worktree remove .worktrees/<task-slug>
   git branch -d agent/<task-slug>
   ```

5. Do not use `git worktree remove --force`, `git branch -D`, `git worktree prune`, `git clean`, or broad filesystem deletion as a shortcut. If cleanup reports uncommitted files or any ambiguity, stop and preserve the worktree.
6. Never delete the remote branch automatically unless the user separately requests it or the repository's authorized PR workflow explicitly manages that lifecycle.

If the work is not merged, keep the worktree and branch so the user can continue reviewing or request changes. Do not delete it just because the task session has ended.

### 9. Capture reusable lessons

At the end of a task, consider whether a repeated failure, confusing repository convention, missing validation step, or recurring migration issue should become a durable rule.

- Propose or add only lessons that are verified, reusable, and specific to this repository; avoid recording one-off errors or speculative assumptions.
- When adding a rule to `AGENTS.md`, keep it concise, place it in the relevant section, and validate the Markdown/diff. Mention the rulebook change in the task summary.
- Never weaken secret handling, activation gates, review requirements, or other safety rules as a convenience. If a proposed rule conflicts with an existing rule, preserve the safer rule and explain the conflict.

## Reference tools (MCP)

Use the `nixos` MCP server as the primary source of truth for NixOS, Home Manager, and nixpkgs options and packages. Do not rely on training data when an MCP lookup can answer the question.

| Purpose | Tool | Notes |
|---|---|---|
| NixOS options and packages | `nixos_search` / `nixos_info` | Use `channel="stable"` for the repository's configured stable release (currently intended to be 26.11); use `channel="unstable"` only when the package or option is deliberately sourced from nixos-unstable. |
| Home Manager options | `nixos_search` | Set `source="home-manager"`; verify the exact option path and type. |
| Package versions | `nix_versions` | Use to verify current versions and whether a custom package needs an update. |

If the MCP server is unavailable, report the error and do not invent package attributes or option names. You may continue with repository inspection or formatting work that does not require the unavailable lookup, but do not guess the missing NixOS/Home Manager facts.

## Commands

Run commands from the repository root unless stated otherwise.

```bash
# Repository state and whitespace checks
git status --short
git diff --check
git diff

# Flake validation
nix flake check

# Build one host without activating it
nixos-rebuild build --flake .#<host>

# Activate only after explicit user confirmation
sudo nixos-rebuild switch --flake .#<host>

# Reboot into a newly built generation only after explicit user confirmation
sudo nixos-rebuild boot --flake .#<host>

# Update inputs (all, or one named input)
nix flake update
nix flake update <input>

# Format using the formatter configured by the flake
nix fmt
```

Flakes backed by a Git repository may omit untracked files from the flake source. Before evaluating or building a change that adds new files, stage those **specific new files** with `git add <path>`. Do not use `git add *`. Do not stage unrelated changes or stage existing user modifications merely as a convenience. Inspect `git status` before and after staging.

## Program request workflow

When the user asks to add or install a program (for example, "add Firefox" or "install ripgrep"), follow this workflow in order.

### 1. Find and verify the package or option

Use the MCP server to confirm the exact package attribute in the repository's intended nixpkgs channel:

```text
nixos_search(query="<program>", type="packages", channel="stable")
```

For a Home Manager option, search with `source="home-manager"` and verify the exact option path. For a NixOS service or option, search the NixOS option documentation.

- Never guess an attribute name or option path.
- Check whether the package is marked broken, insecure, unfree, or otherwise restricted.
- If several plausible packages match, explain the differences and ask the user which one they intend to use.
- If the requested application is already provided by an enabled `programs.*` module, do not add a second raw package entry without a reason.

### 2. Choose the correct ownership layer

Choose based on who uses the program and what it does, not on which location is shorter.

| Use case | Preferred location |
|---|---|
| GUI application or interactive CLI used by one user | That user's Home Manager configuration, usually `modules/hosts/<host>/_users/<user>.nix` |
| Program required by all users on the host or intentionally exposed system-wide | NixOS configuration, usually `environment.systemPackages` or a suitable NixOS `programs.*` module |
| Daemon, system service, PAM, driver, system integration, or host-wide policy | A focused module under `modules/features/` and an import in the relevant host configuration |
| User service or user-specific application settings | Home Manager, using a verified `services.*` or `programs.*` option |
| Tool needed only while building a derivation | The derivation's `nativeBuildInputs` or `buildInputs`, as appropriate; not a user or system package list |

If the user has not specified the target host or user and it cannot be inferred safely from the request, ask one focused question before editing.

### 3. Prefer the module that owns the program

- Prefer a supported `programs.<name>.enable = true` or `services.<name>.enable = true` module when it provides the requested integration.
- Use `home.packages` for a user-level package when no suitable Home Manager module is needed.
- Use `environment.systemPackages` only when system-wide availability is intended.
- Do not enable a program module and separately add its package to a package list unless the module documentation or the configuration requires it.
- Do not install a service executable in a user's profile just to make a system service find it. Configure the service's package or executable path through the relevant NixOS service option.
- Keep package source selection consistent. Do not mix stable and unstable builds of the same application without a deliberate, documented reason.

Example user-level package entry:

```nix
{ pkgs, ... }:
{
  home.packages = [
    pkgs.<package>
  ];
}
```

Example feature module shape:

```nix
# modules/features/<feature>.nix
{ inputs, ... }:
{
  flake.nixosModules.<feature> = { config, lib, pkgs, ... }: {
    # NixOS options for this feature.
  };
}
```

### 4. Wire feature modules into the host

If a new feature module is created, import it in the target host's `configuration.nix`:

```nix
{
  imports = [
    # Existing imports...
    self.nixosModules.<feature>
  ];
}
```

Always use `self.nixosModules.<name>` for these imports. Do not use `config.flake.nixosModules.<name>` inside `imports`; that pattern can cause infinite recursion.

Do not create a feature module for a setting that belongs only to one Home Manager user. Conversely, do not put host-wide services or hardware configuration in a user's Home Manager fragment.

### 5. Stage new files and inspect the diff

Before a flake evaluation/build, stage any new files explicitly so that the flake source can see them:

```bash
git add modules/features/<feature>.nix
```

For existing tracked files, inspect `git diff` and `git status`; do not stage unrelated work. Never use `git add *`.

### 6. Format and validate

Format only the files changed for this task (see **Formatting and code quality**). Then validate proportionally:

- Package-only or Home Manager option change: evaluate/build the affected host.
- New feature module or changed module wiring: run `nix flake check` and build the affected host.
- Shared module or shared input change: validate every affected host.

Example:

```bash
nixos-rebuild build --flake .#<host>
```

A successful build is not permission to activate the configuration. Never run `switch` or `boot` without explicit confirmation.

If validation fails, report the exact command and relevant error. Do not make random changes, invent hashes, or loop through speculative fixes. Make a correction only when the cause is understood, then rerun the relevant validation.

### 7. Commit only when appropriate

When the user requests a complete change including a commit, and validation succeeds, use a clear Conventional Commit message where it fits the repository history:

```bash
git commit -m "feat(<scope>): add <program>"
git commit -m "feat(<feature>): enable <service>"
```

Suggested scopes: `desktop`, `fx506hm`, `wsl-nixos`, `home`, `features`, `dedup`.

Commit after a successful build when completing the requested implementation workflow. Do not commit failed or unvalidated changes. Do not include unrelated staged files; inspect `git diff --cached` first.

## NixOS and Home Manager ownership and conflict rules

NixOS and Home Manager are separate module systems with separate option namespaces. Similar-looking option paths do not automatically refer to the same setting. For example, a NixOS `programs.*` option and a Home Manager `programs.*` option may configure different parts of the system.

Before changing a setting:

1. Identify whether the option belongs to NixOS or Home Manager using the MCP reference tools.
2. Locate the module that currently owns the setting.
3. Check whether another imported module also defines the same option.
4. Check whether Home Manager is integrated through NixOS and inspect the existing `home-manager` configuration before changing its integration settings.

Rules:

- Put NixOS options in NixOS modules and Home Manager options in the relevant Home Manager user module.
- Do not put a Home Manager option at the top level of a NixOS module, or a NixOS service option inside a user's Home Manager configuration.
- Avoid defining the same setting in multiple files. Prefer one clear owner and one source of truth.
- When multiple definitions are intentional, understand Nix module priority and merging before changing them.
- Use `lib.mkDefault` for a genuine default that another module or host may override.
- Use `lib.mkForce` only when overriding a stronger definition is intentional, necessary, and documented. Never use it just to silence an unexplained conflict.
- Use `lib.mkIf` for conditional module configuration; avoid ad hoc conditionals that force option evaluation too early.
- Do not change `home-manager.useGlobalPkgs`, `home-manager.useUserPackages`, `extraSpecialArgs`, or the Home Manager release/input relationship as part of an unrelated package request.
- If `home-manager.useGlobalPkgs = true` is already configured, preserve it so NixOS and Home Manager use the intended shared package set. Do not enable or disable it without checking the existing design and the consequences for overlays and `nixpkgs.config`.
- Do not assume NixOS and Home Manager package lists are interchangeable. The correct location depends on ownership, runtime requirements, and intended availability.

### Duplicate packages: system vs Home Manager

A package appearing in both `environment.systemPackages` and a user's `home.packages` is a **candidate duplicate**, not automatically a bug.

Important distinctions:

- If both entries resolve to the same derivation/store path, Nix generally reuses that store path; it does not create two independent copies merely because two profiles reference it.
- The duplicate references may still cause confusing ownership, profile/PATH precedence, or unexpected version selection.
- Matching package names do not prove that the derivations are identical. Different nixpkgs inputs or versions can produce different derivations.
- Only compare the explicit package lists. Do not treat every transitive runtime/build dependency in a package closure as an independently installed duplicate.
- A `programs.*` module can add a package to a final package list without an explicit `pkgs.<name>` line. The evaluated list is therefore more useful than a text-only search, but source inspection is still needed to find the owner.

#### Detection workflow — read-only

Run the following for each relevant host/user pair. Replace the example values with the target host and user.

```bash
host=desktop
user=antonio
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

nix eval --json ".#nixosConfigurations.${host}.config.environment.systemPackages" \
  --apply 'map (p: {
    pname = p.pname or p.name;
    name = p.name;
    version = p.version or "";
    drvPath = p.drvPath or "";
    outPath = p.outPath or "";
  })' > "$tmpdir/system.json"

nix eval --json ".#nixosConfigurations.${host}.config.home-manager.users.${user}.home.packages" \
  --apply 'map (p: {
    pname = p.pname or p.name;
    name = p.name;
    version = p.version or "";
    drvPath = p.drvPath or "";
    outPath = p.outPath or "";
  })' > "$tmpdir/home.json"

jq -r '.[] | [.pname, .name, .version, .drvPath, .outPath] | @tsv' \
  "$tmpdir/system.json" | sort > "$tmpdir/system.tsv"
jq -r '.[] | [.pname, .name, .version, .drvPath, .outPath] | @tsv' \
  "$tmpdir/home.json" | sort > "$tmpdir/home.tsv"

cut -f1 "$tmpdir/system.tsv" | sort -u > "$tmpdir/system-names.txt"
cut -f1 "$tmpdir/home.tsv" | sort -u > "$tmpdir/home-names.txt"
comm -12 "$tmpdir/system-names.txt" "$tmpdir/home-names.txt" > "$tmpdir/candidates.txt"

while IFS= read -r pname; do
  [ -n "$pname" ] || continue
  printf '\n=== %s ===\n' "$pname"
  printf '%s\n' '[NixOS]'
  awk -F '\t' -v p="$pname" '$1 == p { print }' "$tmpdir/system.tsv"
  printf '%s\n' '[Home Manager]'
  awk -F '\t' -v p="$pname" '$1 == p { print }' "$tmpdir/home.tsv"
done < "$tmpdir/candidates.txt"
```

This reports packages with the same `pname` in both evaluated lists and shows their package names, versions, derivation paths, and output paths. Treat the results as candidates for manual review:

1. Same `drvPath`/`outPath`: likely the same build is referenced in both profiles. Decide whether both profiles need to expose it.
2. Same `pname`, different version or derivation path: investigate whether stable/unstable inputs or overlays are producing conflicting versions.
3. Similar names but different `pname`: review manually; naming conventions can differ between packages.
4. No overlap in these lists does not rule out a program being exposed through wrappers, shell configuration, service-specific package options, or other modules.

Use source searches to help locate declarations, for example:

```bash
rg -n --glob '*.nix' 'firefox|programs\.firefox|environment\.systemPackages|home\.packages' modules/
```

A text search is a navigation aid, not proof of ownership: modules, aliases, `with pkgs`, and generated options can hide the source of a final package entry. Inspect the relevant imports and module definitions before proposing a change. Do not search secret paths or files covered by `.readignore`.

#### Resolution rules — change only after user approval

Choose one owner for each confirmed duplicate based on actual use:

| Situation | Preferred owner | Typical action |
|---|---|---|
| Only one user on the host needs the interactive application | Home Manager | Keep the user's HM entry/module; remove the system entry if no system requirement exists. |
| All users intentionally need the application in the system profile | NixOS | Keep the system entry/module; remove redundant HM entries unless a user-specific version is intentional. |
| It is configured by a `programs.*` module | That module's layer | Keep the module and remove a redundant raw package entry in the same or other layer when safe. |
| A system service needs the executable | NixOS service configuration | Keep/configure the service's declared package or executable path; do not rely on a user's profile. |
| It is an interactive CLI used only by one user | Home Manager | Prefer the user's profile unless a host-wide requirement exists. |
| Different versions are intentionally required | Both, with explicit rationale | Document why the versions differ and ensure PATH and command selection are predictable. |

Never choose NixOS or Home Manager merely because one looks cleaner. Base the decision on who invokes the program, how it is configured, and whether a system service or other host-level component requires it.

#### Service dependency checks

Before removing a system package, inspect the relevant service configuration and its references. Look for:

- `services.<name>.package` or equivalent service package options;
- `systemd.services.<name>.path`;
- explicit store paths in `ExecStart`, scripts, or wrapper definitions;
- `environment.systemPackages` additions made by service modules;
- other modules that import or reference the package.

Do not rely on `grep` alone to prove that a service does or does not depend on a package. A service should normally refer to its executable through an explicit package option, `lib.getExe`, or an explicit service `path`, rather than depending accidentally on a user's or system profile's `PATH`.

Never remove a package that a service or system script requires. If the dependency is unclear, stop and report the uncertainty instead of removing it.

#### Safe deduplication procedure

1. Report the candidate, both evaluated derivations, the likely source locations, and the proposed owner.
2. Wait for the user's approval before changing package ownership.
3. Change one package at a time and keep the diff focused.
4. Format the touched file and build the affected host.
5. If the build fails, report the exact error. Revert only the change made for that package if the user has authorized the revert; do not attempt unrelated alternatives.
6. Do not commit until the relevant build succeeds and the user has requested or authorized a commit.

## Update routines

### A. Update flake inputs

- **Never** edit `flake.lock` manually.
- Use `nix flake update` for all inputs or `nix flake update <input>` for a single input.
- Do not update every input as a side effect of an unrelated package installation.
- After updating, inspect `git diff -- flake.lock` and run `nix flake check`.
- Build every affected host before asking for permission to activate the result.
- If an update causes a regression, report the changed input and error. Do not repeatedly update inputs in the hope that the issue disappears.

### B. Update a custom package

If the repository contains owned packages under `packages/`, prefer `nix-update` over manual version/hash edits when appropriate:

```bash
nix run nixpkgs#nix-update -- <attribute> --flake
```

- Check whether the package defines a `passthru.updateScript`; use it only when its behavior is understood and appropriate.
- Review every changed field, including `version`, `hash`, `vendorHash`, and `cargoHash`.
- Build the specific package after updating it.
- Do not update custom packages unless requested or necessary for the task.

## Hash update workflow

When a custom package needs a source hash refreshed:

1. Identify the fetcher (`fetchurl`, `fetchFromGitHub`, `fetchgit`, `fetchCargoVendor`, etc.).
2. Confirm the source URL/revision and the exact fetcher semantics.
3. Compute the hash using the appropriate Nix prefetch command for that fetcher. For example, for a URL fetched with `fetchurl`:

   ```bash
   nix-prefetch-url <url>
   nix hash convert --hash-algo sha256 --to sri "$(nix-prefetch-url <url>)"
   ```

4. Replace only the hash field that corresponds to that source.
5. Validate by building the specific package.
6. If the build reports a hash mismatch, do not invent or guess a hash. Re-check the URL, revision, fetcher, and archive contents, then compute it again.

Do not apply a `fetchurl` hash procedure to `fetchFromGitHub`, `fetchgit`, or Cargo vendor hashes without checking the fetcher's expected hash type and contents.

### Extended hash-maintenance rules

Hash updates must be based on the exact source inputs and fetcher semantics. A hash is not interchangeable merely because two fetchers download the same upstream project.

- Check whether the package has separate hashes for source archives, Cargo dependencies (`cargoHash`), vendored dependencies (`vendorHash`), npm/pnpm dependencies (`npmDepsHash` or the attribute used by that derivation), or another fixed-output stage. Update only the hash for the stage that failed.
- For unpacked source fetchers such as `fetchFromGitHub`, verify the owner, repository, revision/tag, archive URL, and whether the fetcher hashes unpacked contents. Do not copy a hash from a release page or another package expression.
- For `fetchgit`, Git submodules, Cargo, npm, and other dependency fetchers, use the matching fetcher or package update mechanism. Do not substitute a raw archive hash for a recursive/vendor hash.
- When the correct hash is not obvious, a temporary `lib.fakeHash` can be used as a diagnostic only if the package's build reaches that fetch step. Read the resulting `got:` hash from the build error, verify that the failing fetcher and inputs are the intended ones, then replace the placeholder immediately. **Never leave `lib.fakeHash` or another placeholder in a finished change.**
- If a build fails before reaching the fetch step, do not treat the reported failure as a hash result. Resolve or report the earlier failure first.
- If multiple hashes fail, update and validate one hash at a time so each result is attributable to a specific fetcher.
- After updating a package version, inspect the upstream release notes and package metadata for changed build inputs, patches, dependencies, platforms, or install phases. A new hash alone does not make an old package expression compatible with a new release.
- Do not change `flake.lock` to solve a package-local hash mismatch unless the evidence shows that the relevant flake input itself must be updated and the user requested that update.
- Review the complete diff and build the exact package output. If the package output attribute is unclear, inspect `flake show` or the flake's package definitions; do not guess an output name.

## NixOS and Home Manager warning remediation

When `nixos-rebuild build`, `nix flake check`, or an evaluation reports warnings about deprecated, renamed, obsolete, or removed options or attributes, treat them as maintenance findings to diagnose. Do not silence them blindly.

### 1. Capture and classify the warning

For each warning, record:

- the exact warning text (including the proposed replacement, if stated);
- the affected host and, where relevant, Home Manager user;
- the option or attribute path involved;
- the source file and line that defines it, if identifiable;
- whether it is a warning, an evaluation failure, or a build failure.

Classify it before editing:

| Warning type | What to investigate |
|---|---|
| Renamed option | The new option path and whether its type/default/meaning changed. |
| Deprecated option | The removal release, migration guidance, and supported replacement. |
| Obsolete option | Whether it is now redundant, has a replacement, or should simply be removed. |
| Removed/unknown option | Whether the configuration targets the intended nixpkgs release or an incompatible module/input. |
| Deprecated package or attribute | The replacement package, output attribute, or supported upstream source. |
| Upstream package/build warning | Whether the warning comes from the package expression, a dependency, or the user's module configuration. |
| Systemd/service warning | Whether the unit is still valid and whether the warning affects runtime behavior. |

Do not treat every line containing the word `warning` as an obsolete NixOS option. Keep the warning's origin and context.

### 2. Verify the supported replacement

- Use the `nixos` MCP server before changing NixOS, nixpkgs, or Home Manager option names.
- For NixOS options, look up both the old path and the proposed new path in the repository's configured stable channel. Use the `unstable` channel only if that is the channel intentionally supplying the option or package.
- For Home Manager options, perform the lookup with `source="home-manager"`; do not assume that a similarly named NixOS option has the same behavior or type.
- Check the option description, type, default, read-only status, declarations, and deprecation/removal message where available. Confirm that the replacement preserves the existing intent, not just the spelling.
- For package attributes, verify the replacement package and its current version with the MCP package/version tools. Check whether the old attribute is an alias, has been removed, or has changed behavior.
- If the warning points to a migration between nixpkgs releases, check the release notes or migration notes for the exact target release. Do not apply migration advice for a different release without explaining why it applies.
- If MCP is unavailable or the replacement cannot be verified, stop the semantic edit and report the missing evidence. You may still locate the declaration and provide a read-only diagnosis.

### 3. Locate every declaration and understand its scope

- Search the repository for the exact option/attribute path and inspect all matching declarations, imports, and shared modules.
- Check whether the declaration is in a host module, a shared feature module, a Home Manager user fragment, an overlay, or a custom package.
- Before changing a shared module, identify every host that imports it and every affected user.
- Do not rely on a single `grep` result to establish that an option is unused or safe to remove. Follow imports and inspect the evaluated configuration when necessary.
- Do not access files matching `.readignore` while locating declarations.

### 4. Apply the smallest semantic migration

- Prefer the explicit replacement supplied by the warning or verified documentation.
- Preserve the original value and behavior unless the migration guidance requires a deliberate change. If the new option has a different type or semantics, explain the difference before editing.
- If an option is obsolete and has no replacement because its behavior is now the default, remove only that redundant declaration after verifying the documented default for the target channel.
- If an old setting has been split across multiple new options, map each old behavior deliberately; do not mechanically rename the prefix.
- Do not suppress the warning by disabling warning output, overriding the warning list, using `lib.mkForce` without a semantic reason, or hiding the module that emitted it.
- Do not use `disabledModules`, compatibility aliases, or version pinning merely to make the warning disappear unless the migration documentation specifically requires it and the user approves the trade-off.
- Make one logically related migration at a time. Avoid mixing broad refactors, package updates, or formatting churn into a warning fix.

### 5. Validate and confirm the warning is resolved

For each affected host, run the smallest useful checks first, then build the configuration:

```bash
# Evaluate the warnings declared by the completed NixOS configuration
nix eval --json '.#nixosConfigurations.<host>.config.warnings'

# Build without activating the configuration
nixos-rebuild build --flake .#<host>
```

- Use `nix flake check` as well when the change affects flake-parts modules, flake outputs, or module registration.
- Build every host that consumes a changed shared module; do not validate only the host used to discover the warning.
- Re-run the build and inspect the output to confirm that the original warning is gone. Also inspect any new warnings; a replacement that creates a different warning is not a successful migration.
- A successful build does not prove that a service behaves correctly at runtime. For service/unit warnings, report what was validated and what still requires runtime observation after the user activates the configuration.
- Never run `nixos-rebuild switch` or `boot` as part of warning cleanup without explicit approval for that exact activation.

### Warning-remediation safety rules

- **Do not batch-fix every warning automatically.** Prioritize by severity, removal timeline, and actual impact; present ambiguous or behavior-changing migrations for user approval.
- **Do not delete a declaration simply because it is marked deprecated.** It may still be required for the currently pinned channel or may have a replacement with different semantics.
- **Do not change the nixpkgs channel or update flake inputs just to silence a warning.** Treat that as a separate upgrade task with its own validation.
- **Do not suppress warnings globally.** Fix the underlying declaration or report why it cannot safely be fixed.
- **Do not invent a replacement option or package attribute.** If the warning and reference tools do not establish one, stop and report the uncertainty.
- After each migration, inspect `git diff`, run `git diff --check`, format touched Nix files, and validate the affected host(s).

## Formatting and code quality

### Formatting

- Use the formatter declared by the flake as the source of truth.
- Prefer formatting only files touched by the current task. If the project uses `nixfmt`, run it directly on the changed `.nix` files; use `nix fmt` when the configured flake formatter's intended scope is appropriate.
- Do not mass-format the repository during an unrelated change.
- After formatting, inspect `git diff` to ensure the formatter did not introduce unrelated churn.
- Never run formatters on secret files or paths excluded by `.readignore`.

Examples (use the command supported by the repository):

```bash
nixfmt modules/features/<feature>.nix
nixfmt modules/hosts/<host>/configuration.nix
nix fmt
```

### Nix style

- Follow the formatter's output; do not fight it with manual alignment.
- Prefer explicit attribute access, such as `pkgs.git`, over `with pkgs;` in new code.
- Use the smallest necessary module argument set, for example `{ config, lib, pkgs, ... }:`.
- Keep modules focused and self-contained. A module should have one clear responsibility.
- Reuse existing feature modules and helpers where appropriate; avoid creating near-duplicate modules.
- Prefer `lib.mkIf`, `lib.mkDefault`, and the standard module system over custom evaluation-time logic.
- Avoid `lib.mkForce` unless there is a specific, documented reason.
- Do not read `config` values in ways that create import cycles or infinite recursion.
- Use `self.nixosModules.<name>` for feature imports, never `config.flake.nixosModules.<name>` in `imports`.
- Keep Home Manager fragments in the established `_users/` location and ensure they are imported by the correct host/user configuration.
- Avoid commented-out stale configuration. Remove it only when its purpose is understood and the user has authorized the cleanup.

### Linting and static checks

If available in the repository's development environment, run relevant tools on changed files:

```bash
statix check modules/
deadnix modules/
```

- Do not assume `statix` or `deadnix` is installed; check availability first.
- Treat lint output as findings to review, not instructions to apply blindly.
- Do not make unrelated style or refactoring changes just to silence every warning.
- Run `git diff --check` before finishing.

### Proportional validation

| Change | Minimum useful validation |
|---|---|
| Formatting-only change | Formatter plus `git diff --check` |
| Comment/documentation-only change | `git diff --check`; no Nix build is normally needed |
| Package list or Home Manager setting | Build the affected host |
| NixOS option or service change | Evaluate/build the affected host |
| New module or changed imports | `nix flake check` plus build the affected host |
| Shared feature used by multiple hosts | `nix flake check` plus build all affected hosts |
| Flake input/lock update | `nix flake check` plus builds for affected hosts |

Do not run a full build for a formatting-only change. Conversely, do not treat successful formatting as validation of Nix semantics.

## Repository maintenance and cleanup

### Routine inspection

Before and after maintenance work, inspect:

```bash
git status --short
git diff --check
git diff --stat
```

For a final review, inspect both unstaged and staged changes:

```bash
git diff
git diff --cached
```

### Safe cleanup rules

- Remove unused imports, dead definitions, stale comments, or obsolete package entries only after verifying that they are genuinely unused.
- Check all hosts and users that may import a shared module before removing or renaming it.
- Do not delete files, directories, modules, old configurations, or lock-file entries without explicit user confirmation.
- Do not remove a package merely because it is not referenced by a simple text search; it may be added by a module or used by a service.
- Do not clean the Nix store or delete old system generations automatically.
- Before any requested garbage collection, explain that deleting old generations can remove rollback options and obtain explicit confirmation.
- Never use broad cleanup commands whose targets or effects have not been inspected.

Useful maintenance commands (inspection/validation only):

```bash
nix flake check
git status --short
git diff --check
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system
```

The generation-listing command is read-only. Use it to review available rollback generations before any user-requested garbage collection; do not assume generation numbers or retention policy.

Commands such as the following are destructive or can remove rollback generations; do not run them without explicit confirmation:

```bash
sudo nix-collect-garbage -d
sudo nix-collect-garbage --delete-older-than 30d
nix profile wipe-history
```

Do not run these commands as routine cleanup. Explain their consequences and let the user choose the retention policy.

## Known pitfalls

- **`self.nixosModules.*` vs `config.flake.nixosModules.*`:** inside `imports = [ ... ]`, use `self.nixosModules.<name>`. Using `config.flake.nixosModules.<name>` can trigger `infinite recursion encountered`.
- **Home Manager options:** do not assume an option exists because a similarly named NixOS option exists. Verify it with `nixos_search` using `source="home-manager"`. In particular, do not use the nonexistent `programs.ssh.startAgent`; verify and use the repository's intended `services.ssh-agent.enable` option when configuring the Home Manager SSH agent.
- **Flake Git visibility:** new untracked files may be omitted from flake evaluation. Stage only the specific new files before evaluating/building.
- **Package overlap:** a package in both system and Home Manager lists is only a candidate duplicate. Compare package identity and derivation paths, then inspect module ownership and service requirements.
- **Insecure packages:** if a package is marked insecure, do not bypass the restriction casually. Verify the exact package name and security implications with the user before adding it to `nixpkgs.config.permittedInsecurePackages` at the appropriate host or Home Manager scope.
- **Unfree packages:** verify the package's licensing status and the repository's existing `allowUnfree` policy before changing configuration.
- **Secrets directory:** create a directory only when required and only if doing so does not violate `.readignore`; never inspect files inside protected secret paths.
- **No guessed hashes:** a hash mismatch is a validation failure to investigate, not a reason to fabricate a hash.

## Secrets policy — CRITICAL

**Never read, print, search, copy, edit, or otherwise access any file matching `.readignore` patterns.** This includes, explicitly:

- `secrets/*.yaml` (encrypted with sops-nix)
- `~/.config/sops/age/keys.txt` (decryption key)
- `~/.ssh/id_*` (SSH private keys)
- Any `*.age`, `*.enc`, `*.key`, or `*.pem` file

The `age` decryption key is outside the repository. Access to encrypted files is forbidden regardless of whether they can be decrypted.

Allowed:

- Read `.sops.yaml` if it is not covered by `.readignore` (it contains public age recipient information).
- Read Nix modules that reference secret paths, such as `sops.secrets."ssh/github_ed25519".path` or `config.sops.secrets.*`.
- Propose changes to secret declarations without opening the secret payload.
- Explain how the user can add or modify a secret locally with `sops`.

Forbidden:

- Read any file under `secrets/`.
- Search the filesystem for secret values.
- Attempt to decrypt existing secrets.
- Run `sops` against existing protected files.
- Print secret values in logs, diffs, terminal output, or chat.

If a task requires a secret value, stop. Tell the user to edit the appropriate encrypted file locally with `sops`, or use an approved secure out-of-band mechanism. Never ask for private keys or credentials in chat.

## SSH key workflow — reference only

The repository's intended SSH flow is:

1. `sops-nix` decrypts `secrets/<host>.yaml` during activation to `/run/secrets/ssh/github_ed25519` with restrictive permissions.
2. OpenSSH `ssh-agent` runs as a user service; keys are not loaded automatically at startup.
3. `programs.ssh.extraConfig` configures `AddKeysToAgent yes` for `github.com`.
4. On the first Git operation requiring the key in a session, SSH prompts for the passphrase and adds the key to the agent; subsequent operations reuse the agent.
5. `gcr-ssh-agent` is disabled (`services.gnome.gcr-ssh-agent.enable = false`) and the legacy `~/.ssh/id_ed25519` key is kept out of automatic keyring loading according to the user's existing setup.

Do not inspect the key, its backup, the decrypted runtime secret, or any protected secret file while working on this configuration. Verify option names through the Home Manager/NixOS MCP reference before changing this workflow.

## Completion report

When finishing a task, state:

- Which files changed and why.
- Which host/user the change affects.
- Which formatter, evaluations, checks, or builds were run and their outcomes.
- Any unresolved warning, limitation, or follow-up action.
- Whether changes remain uncommitted or were committed (include the commit hash only if a commit was made).

Never claim that a system has been activated unless the user explicitly approved the activation and the command succeeded.
