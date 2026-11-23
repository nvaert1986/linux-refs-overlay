# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Read-only Microsoft ReFS tools: refs-info, refs-ls, refs-cat, refs-extract"
HOMEPAGE="https://github.com/nvaert1986/linux-refs"
# The release tag tarball (top directory linux-refs-${PV}), renamed so it can
# never collide in DISTDIR. The upstream repository is still private until the
# owner releases it; the tarball URL below is the normal public one.
SRC_URI="https://github.com/nvaert1986/linux-refs/archive/refs/tags/v${PV}.tar.gz -> linux-refs-${PV}.tar.gz"
S="${WORKDIR}/linux-refs-${PV}"

# COPYING in the tarball: GPL version 2 only.
LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"

# The tools are plain C against the bundled librefs.a. DT_NEEDED of all four is
# libc.so.6 only (checked with objdump -p), so there is nothing to depend on.
# refs-fuse and the kernel module are separate packages.
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default

	# Upstream builds with -Wall -Wextra -Werror. Newer compilers and LTO
	# (-flto in the user's CFLAGS) raise extra warnings, for instance a false
	# maybe-uninitialized, and -Werror then fails the build for no real
	# reason. Gentoo QA asks that packages do not force -Werror, so drop it;
	# the warnings stay visible.
	sed -i -e 's/ -Werror / /' userspace/Makefile || die
}

src_compile() {
	tc-export CC

	# FUSE_OK= : the top-level Makefile builds refs-fuse whenever libfuse is
	# found. That binary belongs to sys-fs/linux-refs-fuse, so never build it
	# here, whatever happens to be installed.
	#
	# The userspace Makefile has no LDFLAGS of its own and links with
	# $(CC) $(ALLCFLAGS), so the linker flags ride along in CFLAGS.
	emake tools FUSE_OK= CC="$(tc-getCC)" CFLAGS="${CFLAGS} ${LDFLAGS}"
}

src_install() {
	# TOOLS= keeps refs-fuse out of the install list for the same reason.
	emake install PREFIX="${EPREFIX}/usr" DESTDIR="${D}" FUSE_OK= \
		TOOLS="refs-info refs-ls refs-cat refs-extract" \
		CC="$(tc-getCC)" CFLAGS="${CFLAGS} ${LDFLAGS}"

	dodoc README.md docs/USAGE.md
}

pkg_postinst() {
	elog "refs-info, refs-ls, refs-cat and refs-extract read a ReFS volume"
	elog "(device or image file) without mounting it; they never write."
	elog "Optional: sys-fs/linux-refs-fuse mounts a volume through FUSE,"
	elog "sys-fs/linux-refs-kmod adds the 'mount -t refs' kernel driver."
}
