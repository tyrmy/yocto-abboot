SUMMARY = "A/B Boot initramfs"
DESCRIPTION = "Custom initramfs for A/B boot slot switching"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://init \
           file://abboot-init.sh \
           file://switch-root.sh"

S = "${WORKDIR}"

RDEPENDS:${PN} = "busybox util-linux e2fsprogs"

do_install() {
    install -d ${D}/init.d
    install -d ${D}/sbin
    install -d ${D}/bin
    install -d ${D}/dev
    install -d ${D}/proc
    install -d ${D}/sys
    install -d ${D}/mnt
    install -d ${D}/tmp
    install -d ${D}/run
    
    # Install init scripts
    install -m 0755 ${S}/init ${D}/init
    install -m 0755 ${S}/abboot-init.sh ${D}/sbin/
    install -m 0755 ${S}/switch-root.sh ${D}/sbin/
}

FILES:${PN} = "/*"

# This is an initramfs image
inherit image

IMAGE_FSTYPES = "cpio.gz"
IMAGE_ROOTFS_SIZE = "8192"

# Make it a minimal initramfs
IMAGE_FEATURES = ""
IMAGE_LINGUAS = ""
