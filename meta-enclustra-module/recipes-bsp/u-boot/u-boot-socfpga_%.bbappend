FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
FILESEXTRAPATHS:prepend := "${THISDIR}/files/bitstream:"
FILESEXTRAPATHS:prepend := "${THISDIR}/files/configs:"
FILESEXTRAPATHS:prepend := "${THISDIR}/files/devicetree:"

DEPENDS:append = " exported-binaries"

SRC_URI:append = " \
    file://fit_spl_fpga.its \
    file://socfpga_env_on_mmc.appendix \
    file://socfpga_env_on_qspi.appendix \
    file://0001-Add-Enclustra-board-files.patch \
    file://0002-Add-Enclustra-devicetree-to-Makefile.patch \
    file://0003-Enclustra-MAC-address-readout-from-EEPROM.patch \
    file://0004-Add-SI5338-configuration.patch \
    file://0005-mtd-spi-nor-Prevent-a-bricked-S25FL512S-flash.patch \
    file://Si5338-RevB-Registers.h \
"

SRC_URI:append:me-sa2-generic = " \
    file://socfpga_enclustra_mercury_sa2_mmc_defconfig \
    file://socfpga_enclustra_mercury_sa2_qspi_defconfig \
    file://socfpga_enclustra_mercury_sa2.dtsi \
"

SRC_URI:append:me-sa2-d6-7i-d11 = " \
    file://ME-SA2-D6-7I-D11.dtsi \
"

do_add_enclustra_files() {
    cp ${WORKDIR}/enclustra-user.dts ${S}/arch/arm/dts

    ## adjust to seleted boot mode
    sed -i "s|XXX|${UBOOT_CONFIG}|g" ${S}/arch/arm/dts/enclustra-user.dts || true

    ## adjust to selected boot mode
    sed -i "s|XXX|${UBOOT_CONFIG}|g" ${S}/include/configs/socfpga_mercury_*.h || true
}

do_add_enclustra_files:append:me-sa2-generic() {
    cp ${WORKDIR}/socfpga_enclustra_mercury_sa2.dtsi ${S}/arch/arm/dts

    cat ${WORKDIR}/socfpga_enclustra_mercury_sa2_qspi_defconfig ${WORKDIR}/socfpga_env_on_qspi.appendix > ${S}/configs/socfpga_enclustra_mercury_sa2_qspi_defconfig
    cat ${WORKDIR}/socfpga_enclustra_mercury_sa2_mmc_defconfig ${WORKDIR}/socfpga_env_on_mmc.appendix > ${S}/configs/socfpga_enclustra_mercury_sa2_mmc_defconfig
}

do_add_enclustra_files:append:me-sa2-d6-7i-d11() {
    cp ${WORKDIR}/ME-SA2-D6-7I-D11.dtsi ${S}/arch/arm/dts
}

addtask do_add_enclustra_files after do_patch before do_configure

do_compile:prepend() {
    cp -r ${WORKDIR}/Si5338-RevB-Registers.h ${S}/drivers/misc/
}

do_compile:prepend:me-sa2-generic() {
    mkdir -p ${WORKDIR}/handoff
    cp -r ${DEPLOY_DIR_IMAGE}/handoff/* ${WORKDIR}/handoff
    ${PYTHON} ${S}/arch/arm/mach-socfpga/cv_bsp_generator/cv_bsp_generator.py -i ${WORKDIR}/handoff -o ${S}/board/enclustra/mercury_sa2/qts
}

do_compile:append:me-sa2-generic() {
    mkimage -A arm -O linux -T script -C none -a 0 -e 0 -n "Uboot start script" -d ${S}/board/enclustra/bootscripts/sd.cmd boot-sdmmc.scr
    mkimage -A arm -O linux -T script -C none -a 0 -e 0 -n "Uboot start script" -d ${S}/board/enclustra/bootscripts/sd.cmd boot-emmc.scr
    mkimage -A arm -O linux -T script -C none -a 0 -e 0 -n "Uboot start script" -d ${S}/board/enclustra/bootscripts/qspi.cmd boot-qspi.scr
    cp boot-${UBOOT_CONFIG}.scr boot.scr
}

do_pack_bitstream() {
}

addtask do_pack_bitstream after do_compile before do_deploy

do_deploy:append() {
    install -d ${DEPLOYDIR}
    install -m 0644 ${B}/boot-sdmmc.scr ${DEPLOYDIR}/
    install -m 0644 ${B}/boot-emmc.scr ${DEPLOYDIR}/
    install -m 0644 ${B}/boot-qspi.scr ${DEPLOYDIR}/
    install -m 0644 ${B}/boot.scr ${DEPLOYDIR}/
}
