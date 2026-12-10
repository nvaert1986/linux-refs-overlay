# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit linux-mod-r1

DESCRIPTION="Read-only Microsoft ReFS file system kernel module (refs.ko)"
HOMEPAGE="https://github.com/nvaert1986/linux-refs"
# The release tag tarball (top directory linux-refs-${PV}), renamed so it can
# never collide in DISTDIR.
SRC_URI="https://github.com/nvaert1986/linux-refs/archive/refs/tags/v${PV}.tar.gz -> linux-refs-${PV}.tar.gz"
S="${WORKDIR}/linux-refs-${PV}"

# fs/refs is GPL-2.0-only (SPDX headers, COPYING in the tarball).
LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"

pkg_setup() {
	# fs/refs/Kconfig: REFS_FS depends on BLOCK and selects CRC32, CRC64,
	# LZ4_DECOMPRESS and ZSTD_DECOMPRESS (compressed data is decompressed with
	# the kernel's own decompressors). The out-of-tree Kbuild builds the module
	# regardless, so a missing option shows up as an unresolved symbol at load
	# time.
	local CONFIG_CHECK="MODULES BLOCK CRC32 CRC64 LZ4_DECOMPRESS ZSTD_DECOMPRESS"
	linux-mod-r1_pkg_setup

	# INSTALL.md: Linux 6.18 or later (the code uses newer VFS interfaces).
	kernel_is -ge 6 18 || die "linux-refs-kmod needs Linux 6.18 or later, found ${KV_FULL}"
}

src_compile() {
	# fs/refs has a Kbuild file but no Makefile of its own, so build through
	# the top-level Makefile's "kmod" target (make -C KDIR M=fs/refs modules).
	# The eclass puts its toolchain and signing variables in MAKEARGS, which
	# reach that inner kernel make; KDIR is the kernel build directory. The
	# module ends up in fs/refs and is installed into extra/ (the default,
	# as in upstream's INSTALL.md).
	local modlist=( refs=:.:fs/refs:kmod )
	local modargs=( KDIR="${KV_OUT_DIR}" )
	linux-mod-r1_src_compile
}

DOCS=( README.md docs/USAGE.md )

pkg_postinst() {
	linux-mod-r1_pkg_postinst

	elog "Mount a volume read-only with: mount -t refs /dev/DEVICE /mnt"
	elog "The module is loaded on demand; to load it at every boot:"
	elog "  echo refs > /etc/modules-load.d/refs.conf"
	elog "After a kernel update rebuild it with: emerge -1 @module-rebuild"
	elog "Optional: sys-fs/linux-refs-tools (refs-info, refs-ls, refs-cat,"
	elog "refs-extract) and sys-fs/linux-refs-fuse (FUSE mount, no kernel module)."
}
