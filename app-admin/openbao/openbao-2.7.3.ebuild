# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module systemd

DESCRIPTION="A tool for managing secrets (community fork of HashiCorp Vault)"
HOMEPAGE="https://openbao.org/ https://github.com/openbao/openbao"
# The dist tarball ships vendored Go modules and the prebuilt web UI.
SRC_URI="https://github.com/openbao/openbao/releases/download/v${PV}/${PN}-dist-v${PV}.tar.xz"
S="${WORKDIR}/${PN}-dist-v${PV}"

LICENSE="MPL-2.0"
# Vendored Go modules
LICENSE+=" Apache-2.0 BSD BSD-2 CC0-1.0 ISC MIT Unicode-DFS-2016"
# Prebuilt web UI
LICENSE+=" webui? ( 0BSD BlueOak-1.0.0 CC-BY-4.0 )"
SLOT="0"
KEYWORDS="~amd64 ~arm64 ~riscv"
IUSE="+webui systemd"
RESTRICT="test"

BDEPEND=">=dev-lang/go-1.27"
RDEPEND=">=acct-user/openbao-0"

src_compile() {
	local pkg=github.com/openbao/openbao/v2/internal/version
	local ldflags=(
		-X "${pkg}.fullVersion=${PV}"
		-X "${pkg}.CommitDate=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
	)
	# Upstream releases are built without cgo.
	CGO_ENABLED=0 ego build \
		-tags "openbao$(usev webui ' ui')" \
		-ldflags "${ldflags[*]}" \
		-o bin/bao .
}

src_install() {
	dobin bin/bao
	dodoc CHANGELOG.md CONTRIBUTING.md README.md

	insinto /etc/openbao
	newins "${FILESDIR}"/openbao.hcl.example openbao.hcl.example
	insinto /etc/logrotate.d
	newins "${FILESDIR}"/openbao.logrotated openbao
	newinitd "${FILESDIR}"/openbao.initd openbao
	newconfd "${FILESDIR}"/openbao.confd openbao

	use systemd && systemd_dounit "${FILESDIR}"/openbao.service

	keepdir /var/log/openbao /var/lib/openbao
	fowners openbao:openbao /var/log/openbao /var/lib/openbao
	fperms 0700 /var/lib/openbao
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "Copy /etc/openbao/openbao.hcl.example to /etc/openbao/openbao.hcl"
		elog "and adjust it before starting the service."
	fi
}
