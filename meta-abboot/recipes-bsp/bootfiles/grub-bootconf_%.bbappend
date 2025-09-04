# Simple A/B Boot GRUB configuration append
# Just boot to initramfs - let it handle A/B logic

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI += "file://40_custom"

do_install:append() {
    # Install simple GRUB menu entry
    install -m 0755 ${WORKDIR}/40_custom ${D}${sysconfdir}/grub.d/40_custom
}
