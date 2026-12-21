# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Read Microsoft Storage Spaces pools: sspaces-info, sspaces-export (nbd), sspaces-check, sspaces-setup"
HOMEPAGE="https://github.com/nvaert1986/linux-storage-spaces"
# The release tag tarball (top directory linux-storage-spaces-${PV}), renamed
# so it can never collide in DISTDIR.
SRC_URI="https://github.com/nvaert1986/linux-storage-spaces/archive/refs/tags/v${PV}.tar.gz -> linux-storage-spaces-${PV}.tar.gz"
S="${WORKDIR}/linux-storage-spaces-${PV}"

# COPYING in the tarball: GPL version 2 only.
LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"

# Plain C against the bundled libsspaces.a; DT_NEEDED of all four tools is
# libc.so.6 only (checked with objdump -p); no dlopen. nbd-client (for the
# devices sspaces-export serves) and the dm-sspaces module are optional.
src_compile() {
	# The Makefile links with $(CC) $(CFLAGS) and appends its own include
	# flags to CFLAGS, so CFLAGS (with LDFLAGS) go through the environment:
	# on the make command line they would replace those include flags.
	CFLAGS="${CFLAGS} ${LDFLAGS}" emake CC="$(tc-getCC)" tools
}

src_test() {
	CFLAGS="${CFLAGS} ${LDFLAGS}" emake CC="$(tc-getCC)" test
}

src_install() {
	CFLAGS="${CFLAGS} ${LDFLAGS}" emake CC="$(tc-getCC)" \
		install PREFIX="${EPREFIX}/usr" DESTDIR="${D}"
	dodoc README.md RELEASE-NOTES.md
}

pkg_postinst() {
	elog "sspaces-info lists the Storage Spaces pools on a set of disks or images;"
	elog "sspaces-export serves a virtual disk read-only over nbd (use nbd-client,"
	elog "sys-block/nbd); sspaces-check checks a pool. Nothing is ever written."
	elog "sspaces-setup maps a virtual disk through the dm-sspaces kernel target:"
	elog "sys-fs/linux-storage-spaces-kmod."
}
