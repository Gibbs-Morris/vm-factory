# 0001. Separate Linux validation from Windows execution

Accepted

The public project accepts untrusted changes. Hyper-V management grants
substantial control over the workstation. Use an ephemeral GitHub-hosted
Linux runner with read-only contents permission and no deployment credentials.
Run the same scripts in Codex. Never register the workstation as a runner.

Use native Windows Packer and PowerShell on a reviewed revision selected
by the operator. This avoids nested virtualization and keeps Windows tooling
out of guest configuration. CI cannot establish switch connectivity, firmware
compatibility or boot success. Require a separate clone test before release.
