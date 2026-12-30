# vm-factory

Build disposable development VMs from versioned, immutable base images.
The first target is Ubuntu Server 24.04 LTS AMD64 on Windows 11 Hyper-V.

**Foundation stage.** The repository validates an image naming contract and
first-boot security defaults. It has no builder, unattended installer or
deployment command yet. No disk image is distributed here.

## Validate on Linux

Use x86-64 Linux with Bash, Git, curl, jq, Python 3.12 with venv and pip,
GNU coreutils, tar, gzip, unzip, flock and cmp. The reference CI host is Ubuntu 24.04.
Run these commands from a trusted checkout as a regular user.

```bash
bash bootstrap/setup.sh
bash scripts/validate.sh
```

Setup verifies pinned downloads from GitHub Releases, HashiCorp Releases
and PyPI. It installs under ignored `.tools/`, rechecks cached archives
and rebuilds the managed environment in `.tools/installed/`. Keep personal
files outside this directory. Validation requires a fresh setup after changes
to the bootstrap scripts or dependency pins. Setup takes an exclusive lock
on the tools directory. Retry after any concurrent setup or validation exits.
No administrator access or daemon
is required. To use the tools interactively in Bash, run
`source bootstrap/env.sh` in a dedicated shell. This also redirects XDG
cache, data and configuration into the checkout for read-only home directories.

For Codex Cloud set the install script to

```bash
cd /workspace/vm-factory && bash bootstrap/setup.sh
```

No start service is required. Use the existing isolated checkout.
Validation scans the working files and available Git history for secrets,
checks shell, YAML, JSON, workflows and PowerShell, then checks Packer
formatting, syntax, example naming and invalid version rejection. Until
the first builder lands, the example must pass input validation with only
Packer’s expected missing-build diagnostic. Profile validation runs on a
filtered copy so ignored local auto-variable files cannot change the result.
The suite also checks three cloud-init security settings locally.
These checks do not boot a VM
or validate the complete cloud-init schema.

## Check the profile on Windows or Linux

With PowerShell 7.2+ and Packer 1.16.3 on PATH, run the same profile test
used in CI from the repository root. On Linux, activate the tools first
with `source bootstrap/env.sh` in Bash.

```powershell
pwsh -NoProfile -File ./tests/validation/Test-Profile.ps1
```

This checks the single foundation template and example inputs without
Hyper-V. Use the full Linux suite for linting and secret detection.

## First image

[Example inputs](config/examples/base.pkrvars.json) resolve to
`ubuntu-server-24.04-amd64-base-0.1.0`. This is an example identifier.
Keep local overrides in ignored `config/local/`. The
[cloud-config fragment](cloud-init/defaults.yaml) requests SSH password
authentication be disabled and host keys regenerated. Its `disable_root`
setting restricts keys installed by cloud-init. Verify the effective SSH
policy and remove existing root keys before releasing an image. Supply a unique
instance ID and an authorized public key for a non-root user at deployment.
The fragment alone provides no login credentials.

See the [architecture](docs/architecture/overview.md), [host checks](tests/integration/README.md),
[contribution guide](CONTRIBUTING.md) and [security policy](SECURITY.md).

Copyright 2026 Gibbs and Morris. Licensed under [Apache-2.0](LICENSE).
