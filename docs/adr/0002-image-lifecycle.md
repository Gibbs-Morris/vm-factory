# 0002. Version shared images and isolate instance state

Accepted

In-place customization makes replacement unreliable and risks replicating
identities. Use numeric major.minor.patch versions independent of the OS
release. Include OS, release, architecture and profile in the image name.
Reject moving labels such as `latest` as release identifiers.

Use Autoinstall and idempotent shell provisioning for shared state.
Use cloud-init for individual identity and PowerShell for host resources.
Store the immutable disk outside Git. Give each VM a writable copy or child
disk. Retain a parent while any children reference it. Keep durable volumes
outside the disposable disk lifecycle. Replacement requires an inventory of
released digests and attached volumes.
