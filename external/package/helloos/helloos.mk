HELLOOS_VERSION = 0.1
# Only shell/ is synced into the build dir; packages/ and scripts/ are read in place.
HELLOOS_SITE = $(BR2_EXTERNAL_HELLOOS_PATH)/../shell
HELLOOS_SITE_METHOD = local
HELLOOS_DEPENDENCIES = qt5declarative qt5multimedia qt5svg zlib

# Pack packages/<name>/ -> <name>.pkg (tar) and install them next to the shell.
define HELLOOS_PACK_PKGS
	bash $(BR2_EXTERNAL_HELLOOS_PATH)/../scripts/pack.sh $(@D)/pkgs     # via bash: works even if the exec bit was lost
endef
HELLOOS_POST_BUILD_HOOKS += HELLOOS_PACK_PKGS

define HELLOOS_INSTALL_PKGS
	mkdir -p $(TARGET_DIR)/usr/share/helloos/packages
	cp $(@D)/pkgs/*.pkg $(TARGET_DIR)/usr/share/helloos/packages/
	# the init script that starts the UI: installed with mode 0755 here, so it never depends on git/zip file permissions
	$(INSTALL) -D -m 0755 $(HELLOOS_PKGDIR)/S99helloos $(TARGET_DIR)/etc/init.d/S99helloos
	# the boot animation is a committed file (bootanim/boot_anim.zip), nothing is generated
	$(INSTALL) -D -m 0644 $(BR2_EXTERNAL_HELLOOS_PATH)/../bootanim/boot_anim.zip $(TARGET_DIR)/usr/share/helloos/boot_anim.zip
endef
HELLOOS_POST_INSTALL_TARGET_HOOKS += HELLOOS_INSTALL_PKGS

$(eval $(cmake-package))
