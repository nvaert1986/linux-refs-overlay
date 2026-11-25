# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit linux-mod-r1

DESCRIPTION="Read-only device-mapper target for Microsoft Storage Spaces virtual disks (dm-sspaces.ko)"
HOMEPAGE="https://github.com/nvaert1986/linux-storage-spaces"
# The release tag tarball (top directory linux-storage-spaces-${PV}), renamed
# so it can never collide in DISTDIR.
SRC_URI="https://github.com/nvaert1986/linux-storage-spaces/archive/refs/tags/v${PV}.tar.gz -> linux-storage-spaces-${PV}.tar.gz"
S="${WORKDIR}/linux-storage-spaces-${PV}"

# dm/ is GPL-2.0-only (SPDX headers, COPYING in the tarball).
LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"

pkg_setup() {
	# The target is a device-mapper module; the out-of-tree Kbuild builds it
	# regardless, so a missing option shows up as an unresolved symbol at
	# load time.
	local CONFIG_CHECK="MODULES BLOCK MD BLK_DEV_DM"
	linux-mod-r1_pkg_setup

	# README: Linux 6.18 or later (dm_io and the device-mapper interfaces).
	kernel_is -ge 6 18 || die "linux-storage-spaces-kmod needs Linux 6.18 or later, found ${KV_FULL}"
}

src_prepare() {
	default

	# The KUnit suite is for upstream's test kernels; a kernel with KUnit
	# built in would otherwise run it at every load of the module.
	sed -i -e '/sspaces_core_kunit/d' -e '/^ifeq (\$(CONFIG_KUNIT),y)/d' \
		-e '/^endif/d' dm/Kbuild || die
}

src_compile() {
	# dm/ has a Kbuild file but no Makefile of its own: build through the
	# top-level Makefile's "kmod" target (make -C KDIR M=dm modules). The
	# eclass puts its toolchain and signing variables in MAKEARGS, which
	# reach that inner kernel make; the module ends up in dm/ and is
	# installed into extra/.
	local modlist=( dm-sspaces=:.:dm:kmod )
	local modargs=( KDIR="${KV_OUT_DIR}" )
	linux-mod-r1_src_compile
}

DOCS=( README.md RELEASE-NOTES.md )

pkg_postinst() {
	linux-mod-r1_pkg_postinst

	elog "Map a Storage Spaces virtual disk read-only with sspaces-setup"
	elog "(sys-fs/linux-storage-spaces-tools); it loads nothing itself, so"
	elog "load the target first: modprobe dm-sspaces"
	elog "After a kernel update rebuild it with: emerge -1 @module-rebuild"
}
