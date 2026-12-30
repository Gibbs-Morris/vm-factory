# Instructions for vm-factory

- Work in the existing isolated checkout. Create no worktree unless explicitly
  requested. Inspect Git status first and preserve unrelated changes.
- Read README.md and docs/architecture/overview.md before changing an interface.
  Record significant changes in docs/adr and update examples with the code.
- Prefer cross-platform PowerShell 7 for shared automation that can run on
  Windows and Linux. Use portable paths, check native exit codes and isolate
  Hyper-V cmdlets in Windows-only scripts. Keep Linux bootstrap independent
  of PowerShell because it installs the runtime.
- Keep host operations in PowerShell, guest provisioning in idempotent shell,
  instance identity in cloud-init and image inputs under images/. Parameterize
  host values. Never introduce a default switch name, private path or credential.
- Treat external PRs as untrusted. Never run their scripts on a privileged
  host. Keep CI on hosted Linux with contents read, no secrets, no persisted
  credentials and actions pinned to reviewed full commit SHAs.
- Never run a build, register a runner, mutate infrastructure, publish, push
  or change remote settings without explicit authorization. Never add disks,
  seed media, local inputs, private keys or generated outputs to Git.
- Preserve TLS and checksum verification. Review upstream release metadata
  and update pins together. Avoid adding services or abstractions without a
  current consumer.
- From the root run `bash bootstrap/setup.sh` on first use or after dependency
  changes, then `bash scripts/validate.sh` before handoff. Add negative tests
  for new input rules. Check Git status and diffs for unintended files.
- Report failed and unrun checks separately. Linux validation cannot establish
  that Windows builds, unattended installation or clone boot work.
