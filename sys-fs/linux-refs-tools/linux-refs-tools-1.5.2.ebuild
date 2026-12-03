# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Read-only Microsoft ReFS tools: refs-info, refs-ls, refs-cat, refs-extract, refs-recover, refs-log, refs-usn"
HOMEPAGE="https://github.com/nvaert1986/linux-refs"
# The release tag tarball (top directory linux-refs-${PV}), renamed so it can
# never collide in DISTDIR.
SRC_URI="https://github.com/nvaert1986/linux-refs/archive/refs/tags/v${PV}.tar.gz -> linux-refs-${PV}.tar.gz"
S="${WORKDIR}/linux-refs-${PV}"

# COPYING in the tarball: GPL version 2 only.
LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+efs +lz4 +zlib +zstd"

# The tools are plain C against the bundled librefs.a. With both codecs built
# in, DT_NEEDED of all the tools is libc.so.6, liblz4.so.1 and libzstd.so.1 (checked
# with objdump -p); no dlopen. The codecs only decompress compressed ReFS data
# (userspace/refs_codec.c) and are optional, so each is a USE flag. The
# userspace Makefile finds them through pkg-config, which is why a disabled
# flag must also pass REFS_NO_LZ4/REFS_NO_ZSTD: an installed library would be
# picked up otherwise. refs-fuse and the kernel module are separate packages.
# Deflate-compressed qcow2 images (new in 1.5) need zlib (libz.so.1 in DT_NEEDED
# with USE=zlib), found through pkg-config; USE=-zlib passes REFS_NO_ZLIB.
# EFS decryption with the user's own key (--pfx, -o pfx=; new in 1.3)
# needs OpenSSL's libcrypto (libcrypto.so.3, or .so.4 with OpenSSL 4, in DT_NEEDED with USE=efs); the
# Makefile finds it through pkg-config, so USE=-efs passes REFS_NO_EFS.
DEPEND="
	lz4? ( app-arch/lz4:= )
	zstd? ( app-arch/zstd:= )
	efs? ( dev-libs/openssl:= )
	zlib? ( virtual/zlib:= )
"
RDEPEND="${DEPEND}"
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

src_configure() {
	# Any non-empty value disables that codec in the Makefile.
	codec_args=(
		$(usev !lz4 REFS_NO_LZ4=1)
		$(usev !zstd REFS_NO_ZSTD=1)
		$(usev !efs REFS_NO_EFS=1)
		$(usev !zlib REFS_NO_ZLIB=1)
	)
}

src_compile() {
	tc-export CC PKG_CONFIG

	# FUSE_OK= : the top-level Makefile builds refs-fuse whenever libfuse is
	# found. That binary belongs to sys-fs/linux-refs-fuse, so never build it
	# here, whatever happens to be installed.
	#
	# The userspace Makefile has no LDFLAGS of its own and links with
	# $(CC) $(ALLCFLAGS), so the linker flags ride along in CFLAGS.
	emake tools FUSE_OK= CC="$(tc-getCC)" CFLAGS="${CFLAGS} ${LDFLAGS}" \
		"${codec_args[@]}"
}

src_install() {
	# TOOLS= keeps refs-fuse out of the install list for the same reason.
	emake install PREFIX="${EPREFIX}/usr" DESTDIR="${D}" FUSE_OK= \
		TOOLS="refs-info refs-ls refs-cat refs-extract refs-recover refs-log refs-usn" \
		CC="$(tc-getCC)" CFLAGS="${CFLAGS} ${LDFLAGS}" \
		"${codec_args[@]}"

	dodoc README.md docs/USAGE.md
}

pkg_postinst() {
	elog "refs-info, refs-ls, refs-cat, refs-extract, refs-recover, refs-log and refs-usn read a ReFS volume"
	elog "(device or image file) without mounting it; they never write."
	elog "Optional: sys-fs/linux-refs-fuse mounts a volume through FUSE,"
	elog "sys-fs/linux-refs-kmod adds the 'mount -t refs' kernel driver."
}
