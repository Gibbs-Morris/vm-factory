# Windows integration gate

On a trusted Windows 11 Hyper-V host with PowerShell 7.2+, Hyper-V management
tools and native Packer 1.16.3, inspect a reviewed checkout and run

```powershell
pwsh -NoProfile -File ./scripts/windows/Test-BuildHost.ps1
```

The script queries the management service and VM host, prints the Packer
version and lists switches. It fails if the version differs from the release
in `bootstrap/tools.lock` or no switches exist. Verify the Windows binary
against the publisher’s checksums before running it. Select an isolated
switch with the necessary connectivity. It creates no resources.

Once the builder exists, require evidence before promotion.

1. Initialize the pinned plugin, validate the full template and boot from
   verified AMD64 media on a Generation 2 VM. Verify unattended shutdown.
2. Hash the sealed disk. Boot two disposable clones with different NoCloud
   IDs and test keys. Wait for `cloud-init status --wait` on each.
3. Check OS release, package manifest, unique machine IDs and SSH host keys.
   Verify key login, denied password and root login, and absent build access.
4. Reboot and verify stable identity. Destroy only test VMs and their child
   disks. Confirm the parent digest and independent data are unchanged.
