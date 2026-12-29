# linux-refs-overlay

A Portage overlay for [linux-refs](https://github.com/nvaert1986/linux-refs), a read-only Microsoft ReFS
file system driver for Linux, and [linux-storage-spaces](https://github.com/nvaert1986/linux-storage-spaces), which reads Microsoft
Storage Spaces pools. The upstream repositories are still private; the ebuilds use the normal public
tag-tarball URL, so they fetch once it is published.

| Package | Source | Installs | Notes |
|---|---|---|---|
| `sys-fs/linux-refs-tools` | Release tag tarball, built from source | `refs-info`, `refs-ls`, `refs-cat`, `refs-extract`, `refs-recover`, `refs-log`, `refs-usn` and their man pages | Optional `efs` (EFS decryption with your own key, needs `dev-libs/openssl`), `lz4`, `zlib` (deflate-compressed qcow2 images) and `zstd` USE flags (default on); no FUSE |
| `sys-fs/linux-refs-fuse` | Same tarball | `refs-fuse` and its man page | Needs `sys-fs/fuse:3` (libfuse 3.10 or later); optional `efs` (needs `dev-libs/openssl`), `lz4`, `zlib` and `zstd` USE flags (default on) |
| `sys-fs/linux-refs-kmod` | Same tarball | Kernel module `refs.ko` | Built with `linux-mod-r1`; needs Linux 6.18 or later |
| `sys-fs/linux-storage-spaces-tools` | [linux-storage-spaces](https://github.com/nvaert1986/linux-storage-spaces) release tag tarball | `sspaces-info`, `sspaces-export`, `sspaces-check`, `sspaces-setup` and their man pages | Reads Microsoft Storage Spaces pools read-only (ReFS on Storage Spaces, linux-refs 1.4); `sspaces-export` serves a virtual disk over nbd (`sys-block/nbd` for `nbd-client`) |
| `sys-fs/linux-storage-spaces-kmod` | Same tarball | Kernel module `dm-sspaces.ko` | Read-only device-mapper target for `sspaces-setup`; built with `linux-mod-r1`; needs Linux 6.18 or later with device-mapper |

The packages install no common files, so any combination works.

## Layout

```
linux-refs-overlay/
├── metadata/layout.conf
├── profiles/{repo_name,categories}
└── sys-fs/
    ├── linux-refs-tools/{linux-refs-tools-1.0.0.ebuild,linux-refs-tools-1.1.0.ebuild,linux-refs-tools-1.2.0.ebuild,linux-refs-tools-1.3.0.ebuild,linux-refs-tools-1.4.0.ebuild,linux-refs-tools-1.5.0.ebuild,linux-refs-tools-1.5.1.ebuild,linux-refs-tools-1.5.2.ebuild,linux-refs-tools-1.5.3.ebuild,linux-refs-tools-1.5.4.ebuild,linux-refs-tools-1.6.0.ebuild,linux-refs-tools-1.6.1.ebuild,linux-refs-tools-1.6.2.ebuild,linux-refs-tools-1.6.3.ebuild,metadata.xml,Manifest}
    ├── linux-refs-fuse/{linux-refs-fuse-1.0.0.ebuild,linux-refs-fuse-1.1.0.ebuild,linux-refs-fuse-1.2.0.ebuild,linux-refs-fuse-1.3.0.ebuild,linux-refs-fuse-1.4.0.ebuild,linux-refs-fuse-1.5.0.ebuild,linux-refs-fuse-1.5.1.ebuild,linux-refs-fuse-1.5.2.ebuild,linux-refs-fuse-1.5.3.ebuild,linux-refs-fuse-1.5.4.ebuild,linux-refs-fuse-1.6.0.ebuild,linux-refs-fuse-1.6.1.ebuild,linux-refs-fuse-1.6.2.ebuild,linux-refs-fuse-1.6.3.ebuild,metadata.xml,Manifest}
    ├── linux-refs-kmod/{linux-refs-kmod-1.0.0.ebuild,linux-refs-kmod-1.1.0.ebuild,linux-refs-kmod-1.2.0.ebuild,linux-refs-kmod-1.3.0.ebuild,linux-refs-kmod-1.4.0.ebuild,linux-refs-kmod-1.5.0.ebuild,linux-refs-kmod-1.5.1.ebuild,linux-refs-kmod-1.5.2.ebuild,linux-refs-kmod-1.5.3.ebuild,linux-refs-kmod-1.5.4.ebuild,linux-refs-kmod-1.6.0.ebuild,linux-refs-kmod-1.6.1.ebuild,linux-refs-kmod-1.6.2.ebuild,linux-refs-kmod-1.6.3.ebuild,metadata.xml,Manifest}
    ├── linux-storage-spaces-tools/{linux-storage-spaces-tools-1.0.0.ebuild,linux-storage-spaces-tools-1.0.1.ebuild,linux-storage-spaces-tools-1.0.2.ebuild,linux-storage-spaces-tools-1.0.3.ebuild,metadata.xml,Manifest}
    └── linux-storage-spaces-kmod/{linux-storage-spaces-kmod-1.0.0.ebuild,linux-storage-spaces-kmod-1.0.1.ebuild,linux-storage-spaces-kmod-1.0.2.ebuild,linux-storage-spaces-kmod-1.0.3.ebuild,metadata.xml,Manifest}
```

## Installing the overlay (as root)

Portage runs as `portage:portage`, so the overlay belongs in the standard
root-owned location, `/var/db/repos/linux-refs-overlay` — not in a home directory.

```bash
cat > /etc/portage/repos.conf/linux-refs-overlay.conf <<'CONF'
[linux-refs-overlay]
location = /var/db/repos/linux-refs-overlay
sync-type = git
sync-uri = https://github.com/nvaert1986/linux-refs-overlay.git
auto-sync = yes
masters = gentoo
priority = 50
CONF

emaint sync -r linux-refs-overlay
```

`emerge --sync` then keeps it current alongside `::gentoo`.

## Installing linux-refs

```bash
cat >> /etc/portage/package.accept_keywords/linux-refs-overlay <<'EOF2'
sys-fs/linux-refs-tools ~amd64
sys-fs/linux-refs-fuse ~amd64
sys-fs/linux-refs-kmod ~amd64
EOF2
emerge -av sys-fs/linux-refs-tools sys-fs/linux-refs-fuse sys-fs/linux-refs-kmod
```

Pick only the ones you need. The kernel module needs the configured sources of the running kernel in
`/usr/src/linux`, as every external module does.

## Runtime notes

* **Tools:** `refs-info`, `refs-ls`, `refs-cat`, `refs-extract`, `refs-recover`, `refs-log` and `refs-usn` read a device or image file directly and never
  write. With the default `lz4`, `zlib` and `zstd` USE flags they also link
  `liblz4`, `libz` and `libzstd`, which decompress compressed ReFS data and deflate-compressed qcow2 images; without a flag, data compressed with that codec
  cannot be read. The flags also switch the codec off in the build, so an installed library is never picked up
  behind Portage's back.
* **FUSE:** `refs-fuse` links `libfuse3` (`sys-fs/fuse:3`, upstream wants 3.10 or later) and mounts read-only. It
  has the same `lz4`, `zlib` and `zstd` USE flags as the tools.
* **Kernel module:** `mount -t refs /dev/DEVICE /mnt` loads `refs.ko` on demand; to load it at every boot,
  `echo refs > /etc/modules-load.d/refs.conf`. With `USE=modules-sign` the module is signed during the build, so
  kernels that enforce module signatures load it.
* **Kernel options:** `CONFIG_MODULES`, `CONFIG_BLOCK`, `CONFIG_CRC32`, `CONFIG_CRC64`,
  `CONFIG_LZ4_DECOMPRESS` and `CONFIG_ZSTD_DECOMPRESS` (from `fs/refs/Kconfig`: `REFS_FS` depends on `BLOCK` and
  selects the other four; the module needs the kernel's own decompressors from 1.1.0 on).
* **`-Werror`:** upstream builds with `-Werror`; the ebuilds remove it from the userspace Makefile, because newer
  compilers and LTO raise warnings that are not real defects. The kernel build already runs without it.

## Upgrading

```bash
emaint sync -r linux-refs-overlay
emerge -av sys-fs/linux-refs-tools sys-fs/linux-refs-fuse sys-fs/linux-refs-kmod
```

After a kernel update, rebuild the module with `emerge -1 @module-rebuild`.

## Bumping the version

New versions come from the release tags of [linux-refs](https://github.com/nvaert1986/linux-refs/releases).
All three packages share one version.

```bash
cd sys-fs
for p in tools fuse kmod; do
	git mv linux-refs-$p/linux-refs-$p-<old>.ebuild linux-refs-$p/linux-refs-$p-<new>.ebuild
	ebuild linux-refs-$p/linux-refs-$p-<new>.ebuild manifest
done
```

Re-check on every bump: the minimum kernel in upstream's `INSTALL.md`, `fs/refs/Kconfig`, the libfuse minimum in
the Makefile (`pkg-config --atleast-version`), the optional codecs (`LZ4_OK`/`ZSTD_OK` and `REFS_NO_LZ4`/`REFS_NO_ZSTD`
in `userspace/Makefile`, tied to the `lz4`/`zstd` USE flags), whether `-Werror` is still the only warning option in
`userspace/Makefile` (the ebuilds remove it with `sed`) and that `make install` still installs exactly the tools of the ebuilds (seven in 1.5; refs-fuse is its own package), and the optional zlib (`ZLIB_OK`/`REFS_NO_ZLIB`, tied to the `zlib` USE flag).
