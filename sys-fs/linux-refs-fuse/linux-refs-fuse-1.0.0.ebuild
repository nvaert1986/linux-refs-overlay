# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Read-only FUSE driver (refs-fuse) for Microsoft ReFS volumes"
HOMEPAGE="https://github.com/nvaert1986/linux-refs"
# The release tag tarball (top directory linux-refs-${PV}), renamed so it can
# never collide in DISTDIR. The upstream repository is still private until the
# owner releases it; the tarball URL below is the normal public one.
SRC_URI="https://github.com/nvaert1986/linux-refs/archive/refs/tags/v${PV}.tar.gz -> linux-refs-${PV}.tar.gz"
S="${WORKDIR}/linux-refs-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"

# refs-fuse: DT_NEEDED is libfuse3.so.4 and libc.so.6 (objdump -p). The
# upstream Makefile wants libfuse 3.10 or later (pkg-config fuse3), and
# sys-fs/fuse:3 is the slot that ships libfuse3.
DEPEND=">=sys-fs/fuse-3.10:3="
RDEPEND="${DEPEND}"
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default

	# Upstream builds with -Werror; see sys-fs/linux-refs-tools for why it is
	# removed here.
	sed -i -e 's/ -Werror / /' userspace/Makefile || die
}

src_compile() {
	tc-export CC PKG_CONFIG

	# Only this one binary: its Makefile rule also builds librefs.a. LDFLAGS
	# ride along in CFLAGS because the link line is $(CC) $(ALLCFLAGS).
	emake -C userspace build/refs-fuse CC="$(tc-getCC)" CFLAGS="${CFLAGS} ${LDFLAGS}"
}

src_install() {
	# Not "make install": that also installs the other four tools, which
	# belong to sys-fs/linux-refs-tools.
	dobin userspace/build/refs-fuse
	doman man/refs-fuse.1
}

pkg_postinst() {
	elog "refs-fuse mounts a ReFS volume read-only through FUSE; see refs-fuse(1)."
	elog "Optional: sys-fs/linux-refs-tools has refs-info, refs-ls, refs-cat and"
	elog "refs-extract; sys-fs/linux-refs-kmod adds the 'mount -t refs' driver."
}
