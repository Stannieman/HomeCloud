# Installs packages and applies the image customization after the Armbian APT repository has been enabled.
# Enabled from Host/config-homecloud.conf.sh via enable_extension, see the Armbian build framework's extension system.
# The hook point is documented in the build framework's lib/functions/rootfs/customize.sh: all repositories,
# including the Armbian repository, are enabled and apt update has run when it fires.
function post_armbian_repo_customize_image__homecloud() {
	# Pin backports to the same priority as the main suites so new package releases are picked up automatically.
	printf "Package: *\nPin: release n=trixie-backports\nPin-Priority: 500\n" > "${SDCARD}/etc/apt/preferences.d/backports"

	# Never install recommended packages, also on the installed system when doing upgrades later.
	printf 'APT::Install-Recommends "false";\n' > "${SDCARD}/etc/apt/apt.conf.d/99no-install-recommends"

	# Add and remove packages. apt update already ran with all repositories enabled just before this hook.
	chroot_sdcard_apt_get_remove alsa-utils btrfs-progs debsums dosfstools fake-hwclock kbd libcaca0 man-db nano rsync wget wireguard-tools wireless-regdb wpasupplicant
	chroot_sdcard_apt_get upgrade
	chroot_sdcard_apt_get_install cryptsetup git hdparm vim zfsutils-linux zfs-dkms
	chroot_sdcard_apt_get autoremove

	# Prevent the partition from expanding to the full available space.
	chroot_sdcard "echo 4294967296B > /root/.rootfs_resize"

	# Adjust fancontrol configuration for Noctua fan.
	chroot_sdcard "sed -i '/^MINTEMP=.*$/d' /etc/fancontrol"
	chroot_sdcard "sed -i '/^MAXTEMP=.*$/d' /etc/fancontrol"
	chroot_sdcard "sed -i '/^MINSTART=.*$/d' /etc/fancontrol"
	chroot_sdcard "sed -i '/^MINSTOP=.*$/d' /etc/fancontrol"
	chroot_sdcard "sed -i '/^MINPWM=.*$/d' /etc/fancontrol"
	chroot_sdcard "sed -i '/^MAXPWM=.*$/d' /etc/fancontrol"
	chroot_sdcard "printf '\nMINTEMP=hwmon2/pwm1=65' >> /etc/fancontrol"
	chroot_sdcard "printf '\nMAXTEMP=hwmon2/pwm1=70' >> /etc/fancontrol"
	chroot_sdcard "printf '\nMINSTART=hwmon2/pwm1=10' >> /etc/fancontrol"
	chroot_sdcard "printf '\nMINSTOP=hwmon2/pwm1=5' >> /etc/fancontrol"
	chroot_sdcard "printf '\nMINPWM=hwmon2/pwm1=0' >> /etc/fancontrol"
	chroot_sdcard "printf '\nMAXPWM=hwmon2/pwm1=180\n' >> /etc/fancontrol"
	chroot_sdcard "sed -i '/^$/d' /etc/fancontrol"

	# Remove unused scheduled tasks.
	chroot_sdcard "rm /etc/cron.*/fake-hwclock" # Saving time to disk.
	chroot_sdcard "rm /etc/cron.*/apt-compat" # Automatic package updates.
	chroot_sdcard "rm /etc/cron.*/dpkg" # Backup dpkg database.
	chroot_sdcard "rm /etc/cron.*/debsums" # Verifies integrity of installed packages.
	chroot_sdcard "rm /etc/cron.*/man-db" # Updates man database.
	chroot_sdcard "rm /etc/cron.*/armbian-featured" # Refreshes message of the day on SSH login prompt.
	chroot_sdcard "rm /etc/cron.*/zfsutils-linux" # Trims and scrubs ZFS, we do this ourself.
	chroot_sdcard "rm /etc/cron.*/armbian-updates" # Automatic package updates.
	chroot_sdcard "rm /etc/cron.*/armbian-check-battery" # Shuts down when battery is low.

	# Configure ZFS snapshots to be made every Wednesday and Sunday morning.
	chroot_sdcard "printf '\n0  4    * * 0 root /home/mainuser/HomeCloud/Host/createStorageSnapshot.sh' >> /etc/crontab"
	chroot_sdcard "printf '\n0  4    * * 3 root /home/mainuser/HomeCloud/Host/createStorageSnapshot.sh' >> /etc/crontab"

	# Configure a ZFS health check to occur every Sunday morning.
	chroot_sdcard "printf '\n0  5    * * 0 root /home/mainuser/HomeCloud/Host/checkHealth.sh\n' >> /etc/crontab"

	chroot_sdcard "sed -i '/^$/d' /etc/crontab"
}
