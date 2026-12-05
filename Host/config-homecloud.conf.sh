BRANCH=current
BSPFREEZE=yes
BETA=no
BOARD=odroidhc4
HOST=server
BUILD_MINIMAL=yes
KERNEL_CONFIGURE=no
COMPRESS_OUTPUTIMAGE=img
INSTALL_HEADERS=yes
EXTRAWIFI=no
PLYMOUTH=no
AUFS=no
KERNEL_GIT=shallow

# The image customization is done by the homecloud-customize extension: it runs through the
# post_armbian_repo_customize_image hook, which fires after the Armbian repository has been enabled,
# so packages can also be installed from that repository. The hook point is documented in the build
# framework's lib/functions/rootfs/customize.sh. Extension files are looked up in userpatches/extensions.
enable_extension homecloud-customize
