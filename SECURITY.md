# Security policy

Report vulnerabilities privately through GitHub Security Advisories if
private reporting is enabled. Otherwise contact the maintainers privately
or request a private channel without disclosing details. Include the
affected revision, impact and a sanitized reproduction. Never post secrets,
VM exports, seed files or sensitive logs in issues.

Revoke exposed credentials immediately. Notify maintainers privately and
coordinate cleanup of history, logs and artifacts. Removing a file from a
later commit does not remove earlier copies.

Treat external changes to workflows, bootstrap scripts and lockfiles as
executable code. Use GitHub-hosted pull_request jobs with read-only permissions.
Never use pull_request_target to execute PR code or connect the Windows
workstation as a runner. Review changes before running them with any host
privileges. Verify image and tool digests before use.

Keep personal inputs outside Git. The validation gate rejects tracked files
matching the root `.gitignore` even when force-added, including case variants
on Windows. Keep generated seed data under ignored local directories.
Source symlinks are disallowed so validation stays inside the checkout. Inspect the staged diff before committing.
Gitleaks scans repository files and Git history with redacted output. It
cannot guarantee detection of all credentials or inspect private VM disks.
