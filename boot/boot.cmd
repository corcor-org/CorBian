# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian Milk-V Duo S boot script (U-Boot legacy image, compiled with mkimage).
setenv load_addr "0x82300000"
setenv overlay_error "false"
setenv rootdev "/dev/mmcblk0p2"
setenv rootfstype "ext4"
setenv fdtfile "sophgo/sg2000-milkv-duo-s.dtb"
setenv overlay_prefix "sg2000"
setenv extraargs "cma=192M"

test -n "${distro_bootpart}" || distro_bootpart=1
if test -e ${devtype} ${devnum}:${distro_bootpart} corbian.env; then
	load ${devtype} ${devnum}:${distro_bootpart} ${load_addr} corbian.env
	env import -t ${load_addr} ${filesize}
fi

setenv bootargs "root=${rootdev} rootwait rootfstype=${rootfstype} console=ttyS0,115200 earlycon=sbi rw net.ifnames=0 ${extraargs}"

load ${devtype} ${devnum}:${distro_bootpart} ${ramdisk_addr_r} uInitrd
load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} Image
load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} dtb/${fdtfile}
fdt addr ${fdt_addr_r}
fdt resize 65536
for overlay_file in ${overlays}; do
	setenv overlay_applied "0"
	if test -e ${devtype} ${devnum}:${distro_bootpart} dtb/sophgo/overlay/${overlay_prefix}-${overlay_file}.dtbo; then
		load ${devtype} ${devnum}:${distro_bootpart} ${load_addr} dtb/sophgo/overlay/${overlay_prefix}-${overlay_file}.dtbo
		echo "Applying kernel device-tree overlay ${overlay_prefix}-${overlay_file}.dtbo"
		fdt apply ${load_addr} || setenv overlay_error "true"
		setenv overlay_applied "1"
	fi
	if test "${overlay_applied}" = "0"; then
		if test -e ${devtype} ${devnum}:${distro_bootpart} overlay-user/${overlay_file}.dtbo; then
			load ${devtype} ${devnum}:${distro_bootpart} ${load_addr} overlay-user/${overlay_file}.dtbo
			echo "Applying CorBian device-tree overlay ${overlay_file}.dtbo"
			fdt apply ${load_addr} || setenv overlay_error "true"
		fi
	fi
done
if test "${overlay_error}" = "true"; then
	echo "Error applying DT overlay, restoring original DT"
	load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} dtb/${fdtfile}
fi

# The vendor U-Boot sets no serial#; use the SoC efuse serial (FTSN). The
# WiFi driver derives a stable MAC address from serial-number.
if env exists serial#; then
	setenv serial_set "1"
else
	setexpr.l sn0 *0x03050104
	setexpr.l sn1 *0x03050108
	setexpr.l sn2 *0x0305010c
	setexpr.l sn3 *0x03050110
	if test "${sn0}${sn1}${sn2}${sn3}" != "0000"; then
		setenv serial# "${sn0}-${sn1}-${sn2}-${sn3}"
	fi
	setenv sn0
	setenv sn1
	setenv sn2
	setenv sn3
fi

booti ${kernel_addr_r} ${ramdisk_addr_r} ${fdt_addr_r}
