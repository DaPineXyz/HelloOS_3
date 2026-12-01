HELLOOS_VERSION = 0.1
# Only shell/ is synced into the build dir; packages/ and scripts/ are read in place.
HELLOOS_SITE = $(BR2_EXTERNAL_HELLOOS_PATH)/../shell
HELLOOS_SITE_METHOD = local
HELLOOS_DEPENDENCIES = qt5declarative

# Pack packages/<name>/ -> <name>.pkg (tar) and install them next to the shell.
define HELLOOS_PACK_PKGS
	$(BR2_EXTERNAL_HELLOOS_PATH)/../scripts/pack.sh $(@D)/pkgs
endef
HELLOOS_POST_BUILD_HOOKS += HELLOOS_PACK_PKGS

define HELLOOS_INSTALL_PKGS
	mkdir -p $(TARGET_DIR)/usr/share/helloos/packages
	cp $(@D)/pkgs/*.pkg $(TARGET_DIR)/usr/share/helloos/packages/
endef
HELLOOS_POST_INSTALL_TARGET_HOOKS += HELLOOS_INSTALL_PKGS

$(eval $(cmake-package))
