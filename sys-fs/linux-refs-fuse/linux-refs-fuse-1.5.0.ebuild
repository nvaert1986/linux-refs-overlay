# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Read-only FUSE driver (refs-fuse) for Microsoft ReFS volumes"
HOMEPAGE="https://github.com/nvaert1986/linux-refs"
# The release tag tarball (top directory linux-refs-${PV}), renamed so it can
# never collide in DISTDIR.
SRC_URI="https://github.com/nvaert1986/linux-refs/archive/refs/tags/v${PV}.tar.gz -> linux-refs-${PV}.tar.gz"
S="${WORKDIR}/linux-refs-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+efs +lz4 +zlib +zstd"

# refs-fuse: DT_NEEDED is libfuse3.so.4, liblz4.so.1, libzstd.so.1 and libc.so.6
# (objdump -p); no dlopen. The upstream Makefile wants libfuse 3.10 or later
# (pkg-config fuse3), and sys-fs/fuse:3 is the slot that ships libfuse3. The
# codecs are optional (userspace/refs_codec.c) and found through pkg-config,
# so a disabled USE flag also passes REFS_NO_LZ4/REFS_NO_ZSTD; see
# sys-fs/linux-refs-tools.
# EFS decryption with the user's own key (--pfx, -o pfx=; new in 1.3)
# needs OpenSSL's libcrypto (libcrypto.so.3, or .so.4 with OpenSSL 4, in DT_NEEDED with USE=efs); the
# Makefile finds it through pkg-config, so USE=-efs passes REFS_NO_EFS.
# Deflate-compressed qcow2 images (new in 1.5) need zlib (libz.so.1 in DT_NEEDED
# with USE=zlib), found through pkg-config; USE=-zlib passes REFS_NO_ZLIB.
DEPEND="
	>=sys-fs/fuse-3.10:3=
	lz4? ( app-arch/lz4:= )
	zstd? ( app-arch/zstd:= )
	efs? ( dev-libs/openssl:= )
	zlib? ( virtual/zlib:= )
"
RDEPEND="${DEPEND}"
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default

	# Upstream builds with -Werror; see sys-fs/linux-refs-tools for why it is
	# removed here.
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

	# Only this one binary: its Makefile rule also builds librefs.a. LDFLAGS
	# ride along in CFLAGS because the link line is $(CC) $(ALLCFLAGS).
	emake -C userspace build/refs-fuse CC="$(tc-getCC)" CFLAGS="${CFLAGS} ${LDFLAGS}" \
		"${codec_args[@]}"
}

src_install() {
	# Not "make install": that also installs the other tools, which
	# belong to sys-fs/linux-refs-tools.
	dobin userspace/build/refs-fuse
	doman man/refs-fuse.1
}

pkg_postinst() {
	elog "refs-fuse mounts a ReFS volume read-only through FUSE; see refs-fuse(1)."
	elog "Optional: sys-fs/linux-refs-tools has refs-info, refs-ls, refs-cat,"
	elog "refs-extract, refs-recover, refs-log and refs-usn; sys-fs/linux-refs-kmod adds the 'mount -t refs' driver."
}
