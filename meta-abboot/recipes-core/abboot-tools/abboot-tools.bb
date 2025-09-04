SUMMARY = "A/B Boot management tools"
DESCRIPTION = "Tools for managing A/B boot slots, including boot control and update utilities"
LICENSE = "CLOSED"

SRC_URI = "file://abboot-switch \
           file://abboot-status \
           file://abboot-update \
           file://boot-control.h \
           file://boot-control.c \
           file://Makefile"

S = "${WORKDIR}"

DEPENDS = "util-linux"
RDEPENDS:${PN} = "util-linux e2fsprogs"

do_compile() {
    oe_runmake
}

do_install() {
    install -d ${D}${bindir}
    install -d ${D}${sbindir}
    
    # Install compiled boot control utility
    install -m 0755 ${S}/boot-control ${D}${sbindir}/
    
    # Install shell scripts
    install -m 0755 ${S}/abboot-switch ${D}${sbindir}/
    install -m 0755 ${S}/abboot-status ${D}${bindir}/
    install -m 0755 ${S}/abboot-update ${D}${sbindir}/
}

FILES:${PN} = "${bindir}/* ${sbindir}/*"
