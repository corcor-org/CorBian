# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian ARM64 full-install boot script (Milk-V Duo S, serial console).
# Explicit safe DRAM layout for the 42.7 MB 7.3.10 ARM64 Image:
#   kernel_addr_r 0x88000000 (ends ~0x8a8c0000)
#   fdt_addr_r    0x83000000 (fdt resize 65536)
#   load_addr     0x83800000 (env/overlay scratch)
#   ramdisk_addr_r 0x84000000 (unused; below kernel)
# U-Boot default scriptaddr 0x82500000 is left untouched.
setenv kernel_addr_r "0x88000000"
setenv fdt_addr_r "0x83000000"
setenv load_addr "0x83800000"
setenv ramdisk_addr_r "0x84000000"
setenv overlay_error "false"
setenv fdtfile "sophgo/sg2000-milkv-duo-s.dtb"
setenv overlay_prefix "sg2000"
setenv rootdev "UUID=c0b1a0aa-0000-4000-8000-0000000000aa"
setenv rootfstype "ext4"
setenv extraargs "cma=64M"

test -n "${distro_bootpart}" || distro_bootpart=1
if test -e ${devtype} ${devnum}:${distro_bootpart} corbian.env; then
	load ${devtype} ${devnum}:${distro_bootpart} ${load_addr} corbian.env
	env import -t ${load_addr} ${filesize}
fi

setenv bootargs "root=${rootdev} rootwait rootfstype=${rootfstype} console=ttyS0,115200 earlycon rw net.ifnames=0 ${extraargs}"

load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} Image
load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} dtb/${fdtfile}
fdt addr ${fdt_addr_r}
fdt resize 65536
for overlay_file in ${overlays}; do
	if test -e ${devtype} ${devnum}:${distro_bootpart} overlay-user/${overlay_file}.dtbo; then
		load ${devtype} ${devnum}:${distro_bootpart} ${load_addr} overlay-user/${overlay_file}.dtbo
		echo "Applying CorBian ARM64 overlay ${overlay_file}.dtbo"
		fdt apply ${load_addr} || setenv overlay_error "true"
	fi
done
if test "${overlay_error}" = "true"; then
	echo "Error applying DT overlay, restoring original DT"
	load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} dtb/${fdtfile}
fi

if test -e ${devtype} ${devnum}:${distro_bootpart} uInitrd; then
	load ${devtype} ${devnum}:${distro_bootpart} ${ramdisk_addr_r} uInitrd
	booti ${kernel_addr_r} ${ramdisk_addr_r} ${fdt_addr_r}
else
	booti ${kernel_addr_r} - ${fdt_addr_r}
fi
