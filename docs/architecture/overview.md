# Image lifecycle

| Phase | Owner | Inputs and boundary |
| --- | --- | --- |
| Review | Linux and GitHub-hosted CI | Check source and example data without workstation access. |
| Build | Native Windows Packer | Install from verified Ubuntu media in a temporary Hyper-V VM. |
| Provision | Ubuntu Autoinstall and shell | Install the OS, converge shared packages, then remove build identity. |
| Release | Trusted operator | Test clones and record a digest before promoting a read-only VHDX. |
| Deploy | PowerShell and cloud-init | Create disposable disks and supply first-boot identity. |
| Replace | Operator | Recreate from a known version and reconnect independent persistent storage. |

Only review and a read-only Windows preflight are implemented here.

## Boundaries

Keep OS-specific Packer inputs with the release under `images/`. Introduce
a separate Hyper-V source when implementing the builder. The switch, output
path and host capacity belong in operator configuration. Guest scripts must
work without host paths or Hyper-V commands. Extract shared Packer code and
Linux provisioners when there is code to share. Keep setup for the authoring
environment separate from software installed in the guest.

Autoinstall configures the installer. When delivered as cloud-config, use a
top-level `autoinstall` mapping with `version: 1`. Scope temporary installer
access to the isolated build network. Remove the bootstrap account, keys,
seed, logs containing private data, machine ID and cloud-init state before
capture. Deployment supplies fresh NoCloud data to each clone. Never put
persistent data or personal credentials in the base disk.

## Reproducibility and rollback

Pin the Ubuntu point release, verify its signed checksum list and pin the
builder plugin and package sources. Record source revision, exact inputs,
package manifest, tool versions, test results and VHDX SHA-256 alongside
each release in access-controlled artifact storage. VM disks may have
different timestamps and identifiers on rebuild. Never overwrite a released
version. Roll back by selecting a prior verified disk and recreating the VM
after checking data compatibility. Back up persistent volumes separately.

## Decisions and references

- [Execution boundary](../adr/0001-execution.md)
- [Image identity and state](../adr/0002-image-lifecycle.md)
- [Packer validation](https://developer.hashicorp.com/packer/docs/commands/validate)
- [Canonical Autoinstall reference](https://github.com/canonical/subiquity/blob/main/doc/reference/autoinstall-reference.rst)
- [Cloud-init SSH module](https://github.com/canonical/cloud-init/blob/main/cloudinit/config/cc_ssh.py)
