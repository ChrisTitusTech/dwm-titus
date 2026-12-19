# dwm - dynamic window manager
# See LICENSE file for copyright and license details.

.SILENT:

include config.mk

OWNER ?= $(or $(SUDO_USER),$(USER))
USER_HOME ?= $(shell getent passwd "${OWNER}" 2>/dev/null | cut -d: -f6)
XDG_CONFIG_HOME ?= ${USER_HOME}/.config
XDG_DATA_HOME ?= ${USER_HOME}/.local/share
XDG_STATE_HOME ?= ${USER_HOME}/.local/state
DATA_DIR  := ${XDG_DATA_HOME}/dwm-titus
CFG_DIR   := ${XDG_CONFIG_HOME}
DATADIR   ?= ${PREFIX}/share
SYSTEMDUSERDIR ?= ${PREFIX}/lib/systemd/user
CAPITAINE_DARK_THEME = Capitaine-Cursors
CAPITAINE_LIGHT_THEME = Capitaine-Cursors-White
CAPITAINE_LICENSE_DIR = ${DATADIR}/licenses/dwm-titus/capitaine-cursors
run_managed_test = if [ -n "$${DWM_TEST_WORKSPACE:-}" ] && [ -n "$${DWM_TEST_RUNNER_TOKEN:-}" ] && [ "$${TMPDIR:-}" = "$${DWM_TEST_WORKSPACE}" ] && [ -f "$${DWM_TEST_WORKSPACE}/.runner" ] && [ ! -L "$${DWM_TEST_WORKSPACE}/.runner" ] && [ "$$(cat "$${DWM_TEST_WORKSPACE}/.runner" 2>/dev/null)" = "$${DWM_TEST_RUNNER_TOKEN}" ]; then $(1); else scripts/run-tests $(1); fi

SRC = drw.c dwm.c util.c tomlparser.c
OBJ = ${SRC:.c=.o}

INSTALL_COMMANDS = dwm-clipboard-observer \
	scripts/active-audio \
	scripts/dwm-accessibility-settings \
	scripts/check-deps.sh \
	scripts/disable-powersaving \
	scripts/dwm-controlcenter \
	scripts/dwm-default-apps \
	scripts/dwm-desktop-update \
	scripts/dwm-desktop-update-progress \
	scripts/dwm-diagnostics \
	scripts/dwm-display-profile \
	scripts/dwm-display-setup \
	scripts/dwm-initial-update \
	scripts/dwm-keybinds \
	scripts/dwm-weather \
	scripts/dwm-layout-settings \
	scripts/dwm-window-overview \
	scripts/dwm-lock \
	scripts/dwm-lock-watch \
	scripts/dwm-migrate-clipboard-surface \
	scripts/dwm-migrate-update-center-window-rule \
	scripts/dwm-panel-settings \
	scripts/dwm-update-center \
	scripts/dwm-update-center-terminal \
	scripts/dwm-update-center-settings \
	scripts/dwm-quickshell-launcher \
	scripts/dwm-quickshell-controls \
	scripts/dwm-quickshell-controlcenter \
	scripts/dwm-quickshell-network \
	scripts/dwm-quickshell-pointer \
	scripts/dwm-quickshell-state \
	scripts/dwm-quickshell-version-check \
	scripts/dwm-status \
	scripts/dwm-system-health \
	scripts/dwm-system-management \
	scripts/dwm-polkit \
	scripts/dwm-packages.sh \
	scripts/dwm-titus-release \
	scripts/dwm-screenshot \
	scripts/dwm-settings \
	scripts/dwm-settings-display \
	scripts/dwm-settings-display-profiles \
	scripts/dwm-settings-input \
	scripts/dwm-settings-appearance \
	scripts/dwm-settings-font \
	scripts/dwm-settings-picom \
	scripts/dwm-settings-personalization \
	scripts/dwm-settings-wallpaper \
	scripts/dwm-wallpaper-cycle \
	scripts/dwm-settings-theme \
	scripts/dwm-settings-provider \
	scripts/dwm-session-launch \
	scripts/dwm-agent \
	scripts/dwm-agent-diagnose \
	scripts/dwm-crash-watch \
	scripts/dwm-hang-event \
	scripts/dwm-xsettings \
	scripts/dwm-terminal \
	scripts/dwm-utils.sh \
	scripts/dwm-xdg-autostart \
	scripts/dwm-flatpak-setup \
	scripts/install-gearlever \
	scripts/install-herdr \
	scripts/dwm-install-ai-agent \
	scripts/nvidia-gpu \
	scripts/nvidia-suspend-test.sh \
	scripts/nvidia-temp \
	scripts/pkg-scan.py \
	scripts/power-management.sh \
	scripts/protonrestart \
	scripts/theme-apply.sh \
	scripts/dwm-cursor-reload \
	scripts/webapp-create \
	scripts/webapp-launch \
	scripts/xdg-enable-autostart.sh \
	scripts/xscreensaver-setup.sh
INSTALL_COMMAND_NAMES = $(notdir ${INSTALL_COMMANDS})
PRIVILEGED_HELPERS = scripts/dwm-dnf-defaults scripts/dwm-settings-display-root scripts/dwm-desktop-update-root scripts/dwm-initial-update-root
PRIVILEGED_HELPER_DIR = ${PREFIX}/libexec/dwm-titus

RELEASE_NAME = dwm-titus-${VERSION}
RELEASE_ARCHIVE = release/${RELEASE_NAME}.tar.gz
SOURCE_DATE_EPOCH ?= $(shell git log -1 --format=%ct 2>/dev/null || printf '0')

CLIPBOARD_MODULES = xcb xcb-xfixes xcb-res

all: dwm dwm-clipboard-observer

.c.o:
	${CC} ${CPPFLAGS} ${CFLAGS} -c $<

${OBJ}: config.h config.mk Makefile
drw.o: drw.h util.h
dwm.o: drw.h util.h tomlparser.h
util.o: util.h
tomlparser.o: tomlparser.h

config.h:
	cp config.def.h $@

dwm: check-build-deps ${OBJ}
	${CC} -o $@ ${OBJ} ${LDFLAGS} ${LDLIBS}

dwm-clipboard-observer: clipboard-observer.c config.mk Makefile
	${CC} ${CPPFLAGS} ${CFLAGS} -o $@ clipboard-observer.c ${LDFLAGS} $$( ${PKG_CONFIG} --cflags --libs ${CLIPBOARD_MODULES} )

check-clipboard-observer: dwm-clipboard-observer
	$(call run_managed_test,python3 tests/test-clipboard-observer.py)

check-build-deps:
	@command -v "${PKG_CONFIG}" >/dev/null 2>&1 || { \
		echo "Missing required command: ${PKG_CONFIG}" >&2; \
		exit 1; \
	}
	@missing="$$(for module in ${PKG_MODULES} ${CLIPBOARD_MODULES}; do \
		"${PKG_CONFIG}" --exists "$$module" || printf '%s ' "$$module"; \
	done)"; \
	if [ -n "$$missing" ]; then \
		echo "Missing required pkg-config modules: $$missing" >&2; \
		echo "Run ./install.sh or install the matching development packages." >&2; \
		exit 1; \
	fi

clean:
	rm -f dwm dwm-clipboard-observer ${OBJ} *.orig *.rej

native:
	$(MAKE) clean
	$(MAKE) OPTIMISATIONS="${NATIVE_OPTIMISATIONS}" all

install:
	if [ -z "${DESTDIR}" ] && [ "$$(id -u)" -eq 0 ] && \
		{ [ -z "${OWNER}" ] || [ "${OWNER}" = root ]; }; then \
		echo "Refusing to install user files as root. Run install-user as the target user." >&2; \
		exit 1; \
	fi
	if [ "$$(id -u)" -eq 0 ] && [ -n "${OWNER}" ] && [ "${OWNER}" != root ]; then \
		test -n "${USER_HOME}" || { echo "USER_HOME could not be determined." >&2; exit 1; }; \
		command -v runuser >/dev/null 2>&1 || { \
			echo "runuser is required to build user-owned sources without root privileges." >&2; \
			exit 1; \
		}; \
		runuser -u "${OWNER}" -- env HOME="${USER_HOME}" $(MAKE) all; \
	else \
		$(MAKE) all; \
	fi
	/usr/bin/python3 -I scripts/dwm-desktop-update guard-system-install --destdir "${DESTDIR}" \
		--owner "${OWNER}" --user-state "${XDG_STATE_HOME}/dwm-titus/desktop-update" -- $(MAKE) install-files

install-files:
	$(MAKE) install-system-files
	if [ -z "${DESTDIR}" ]; then \
		if [ "$$(id -u)" -eq 0 ]; then \
			target_user="${OWNER}"; \
			if [ -z "$$target_user" ] || [ "$$target_user" = root ]; then \
				echo "Refusing to install user files as root. Run install-user as the target user." >&2; \
				exit 1; \
			fi; \
			command -v runuser >/dev/null 2>&1 || { \
				echo "runuser is required to install user files without root privileges." >&2; \
				exit 1; \
			}; \
			target_uid="$$(id -u "$$target_user")"; \
			runtime_dir="${USER_RUNTIME_DIR}"; \
			if [ -z "$$runtime_dir" ]; then runtime_dir="/run/user/$$target_uid"; fi; \
			set --; \
			if [ -d "$$runtime_dir" ] && [ ! -L "$$runtime_dir" ] && \
				[ "$$(stat -c %u "$$runtime_dir")" = "$$target_uid" ] && \
				[ "$$(stat -c %a "$$runtime_dir")" = 700 ]; then \
				set -- "XDG_RUNTIME_DIR=$$runtime_dir"; \
			fi; \
			runuser -u "$$target_user" -- env -u DBUS_SESSION_BUS_ADDRESS -u XDG_RUNTIME_DIR \
				HOME="${USER_HOME}" "$$@" \
				$(MAKE) install-user-files \
				USER_HOME="${USER_HOME}" OWNER="$$target_user" \
				XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" \
				XDG_DATA_HOME="${XDG_DATA_HOME}" XDG_STATE_HOME="${XDG_STATE_HOME}"; \
		else \
			$(MAKE) install-user-files; \
		fi; \
	else \
		echo "==> DESTDIR set; skipping user configuration."; \
	fi

install-system:
	/usr/bin/python3 -I scripts/dwm-desktop-update guard-system-install --destdir "${DESTDIR}" -- $(MAKE) install-system-files

install-system-files:
	@test -x dwm-clipboard-observer || { echo "Clipboard observer is not built. Run make before install-system." >&2; exit 1; }
	@for input in clipboard-observer.c config.mk Makefile; do \
		test -e "$$input" || { echo "Clipboard observer build input is missing: $$input" >&2; exit 1; }; \
		if [ "$$input" -nt dwm-clipboard-observer ]; then echo "Clipboard observer is stale. Run make before install-system." >&2; exit 1; fi; \
	done
	@test -x dwm || { echo "dwm is not built. Run make before install-system." >&2; exit 1; }
	@for input in ${SRC} ${OBJ} drw.h util.h tomlparser.h config.h config.mk Makefile; do \
		test -e "$$input" || { echo "dwm build input is missing: $$input. Run make before install-system." >&2; exit 1; }; \
		test ! "$$input" -nt dwm || { echo "dwm is stale. Run make before install-system." >&2; exit 1; }; \
	done
	$(MAKE) install-cursors install-app-themes
	@echo ""
	@echo "==> Installing system files..."
	install -Dm755 dwm "${DESTDIR}${PREFIX}/bin/dwm"
	sed "s/VERSION/${VERSION}/g" dwm.1 | install -Dm644 /dev/stdin "${DESTDIR}${MANPREFIX}/man1/dwm.1"
	sed "s|@PREFIX@|${PREFIX}|g" dwm.desktop | \
		install -Dm644 /dev/stdin "${DESTDIR}${XSESSIONSDIR}/dwm.desktop"
	@echo "==> Installing scripts to PATH..."
	for f in ${INSTALL_COMMANDS}; do \
		install -Dm755 "$$f" "${DESTDIR}${PREFIX}/bin/$$(basename "$$f")"; \
	done
	@echo "==> Installing privileged helpers..."
	for f in ${PRIVILEGED_HELPERS}; do \
		sed "s|@PREFIX@|${PREFIX}|g" "$$f" | \
			install -Dm755 /dev/stdin "${DESTDIR}${PRIVILEGED_HELPER_DIR}/$$(basename "$$f")"; \
	done
	install -d -m755 "${DESTDIR}${PREFIX}/share/dwm-titus"
	/usr/bin/python3 -I "${DESTDIR}${PREFIX}/bin/dwm-desktop-update" record-system --source-dir . \
		--destdir "${DESTDIR}" --prefix "${PREFIX}" --manprefix "${MANPREFIX}" \
		--xsessions "${XSESSIONSDIR}" --datadir "${DATADIR}" \
		--commands ${INSTALL_COMMAND_NAMES} --helpers $(notdir ${PRIVILEGED_HELPERS}) \
		--packages $$("${DESTDIR}${PREFIX}/bin/dwm-packages.sh" fedora build) $$("${DESTDIR}${PREFIX}/bin/dwm-packages.sh" fedora source-update)

install-app-themes:
	@echo "==> Installing application themes..."
	rm -rf "${DESTDIR}${DATADIR}/themes/"Dwm-*
	rm -f "${DESTDIR}${DATADIR}/qt5ct/colors/"Dwm-*.conf "${DESTDIR}${DATADIR}/qt6ct/colors/"Dwm-*.conf
	set -e; for theme in assets/themes/Dwm-*; do \
		name=$$(basename "$$theme"); \
		install -d -m755 "${DESTDIR}${DATADIR}/themes/$$name"; \
		cp -a --no-preserve=ownership "$$theme/." "${DESTDIR}${DATADIR}/themes/$$name/"; \
		find "${DESTDIR}${DATADIR}/themes/$$name" -type d -exec chmod 755 {} +; \
		find "${DESTDIR}${DATADIR}/themes/$$name" -type f -exec chmod 644 {} +; \
		for backend in qt5ct qt6ct; do \
			install -Dm644 "$$theme/qt/colors.conf" "${DESTDIR}${DATADIR}/$$backend/colors/$$name.conf"; \
		done; \
	done

install-cursors:
	@echo "==> Installing Capitaine cursor themes..."
	rm -rf \
		"${DESTDIR}${DATADIR}/icons/${CAPITAINE_DARK_THEME}" \
		"${DESTDIR}${DATADIR}/icons/${CAPITAINE_LIGHT_THEME}"
	install -d -m755 "${DESTDIR}${DATADIR}/icons"
	cp -a --no-preserve=ownership "assets/cursors/${CAPITAINE_DARK_THEME}" \
		"${DESTDIR}${DATADIR}/icons/"
	cp -a --no-preserve=ownership "assets/cursors/${CAPITAINE_LIGHT_THEME}" \
		"${DESTDIR}${DATADIR}/icons/"
	find "${DESTDIR}${DATADIR}/icons/${CAPITAINE_DARK_THEME}" \
		"${DESTDIR}${DATADIR}/icons/${CAPITAINE_LIGHT_THEME}" -type d -exec chmod 755 {} +
	find "${DESTDIR}${DATADIR}/icons/${CAPITAINE_DARK_THEME}" \
		"${DESTDIR}${DATADIR}/icons/${CAPITAINE_LIGHT_THEME}" -type f -exec chmod 644 {} +
	install -Dm644 assets/cursors/COPYING \
		"${DESTDIR}${CAPITAINE_LICENSE_DIR}/COPYING"

install-user:
	/usr/bin/python3 -I scripts/dwm-desktop-update guard-user-install "${XDG_STATE_HOME}/dwm-titus/desktop-update" -- $(MAKE) install-user-files

install-user-files:
	@test -n "${USER_HOME}" || { echo "USER_HOME could not be determined." >&2; exit 1; }
	@test "$$(id -u)" -ne 0 || { echo "Refusing to install user files as root. Run install-user as the target user." >&2; exit 1; }
	@echo "==> Installing user files for ${OWNER}..."
	if [ ! -e "${USER_HOME}/.xinitrc" ]; then \
		install -Dm644 scripts/.xinitrc "${USER_HOME}/.xinitrc"; \
	else \
		echo "  Preserving existing ${USER_HOME}/.xinitrc"; \
	fi
	@echo "==> Syncing local repo to data dir..."
	mkdir -p ${DATA_DIR}
	if [ "$$(realpath .)" != "$$(realpath ${DATA_DIR})" ]; then \
		rm -rf "${DATA_DIR}/config" "${DATA_DIR}/scripts"; \
		cp -a --no-preserve=ownership config scripts "${DATA_DIR}/"; \
	fi
	@echo "==> Seeding application config without overwriting user files..."
	mkdir -p ${CFG_DIR}
	for dir in config/*/; do \
		b=$$(basename "$$dir"); \
		if [ "$$b" = quickshell ] || [ "$$b" = agents ]; then \
			continue; \
		fi; \
		dst=${CFG_DIR}/$$b; \
		if [ -L "$$dst" ]; then \
			echo "  Preserving symlink $$dst"; \
			continue; \
		fi; \
		mkdir -p "$$dst"; \
		cp -aL -n --no-preserve=ownership "$$dir"/. "$$dst"/; \
	done
	@echo "==> Seeding dwm-scoped XDG autostart overrides..."
	HOME="${USER_HOME}" XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" \
		XDG_CONFIG_DIRS="${XDG_CONFIG_DIRS}" \
		scripts/seed-autostart-overrides.sh
	@echo "==> Replacing managed Quickshell config..."
	test -n "${CFG_DIR}"
	rm -rf "${CFG_DIR}/quickshell"
	mkdir -p "${CFG_DIR}/quickshell"
	cp -aL --no-preserve=ownership config/quickshell/. "${CFG_DIR}/quickshell"/
	@echo "==> Seeding user config (skipping existing files)..."
	mkdir -p ${CFG_DIR}/dwm-titus
	test -f ${CFG_DIR}/dwm-titus/hotkeys.toml || install -Dm644 config/hotkeys.toml ${CFG_DIR}/dwm-titus/hotkeys.toml
	test -f ${CFG_DIR}/dwm-titus/themes.toml  || install -Dm644 config/themes.toml  ${CFG_DIR}/dwm-titus/themes.toml
	test -f ${CFG_DIR}/dwm-titus/window-rules.toml || install -Dm644 config/window-rules.toml ${CFG_DIR}/dwm-titus/window-rules.toml
	@echo "==> Migrating Update Center window rule..."
	HOME="${USER_HOME}" XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" \
		scripts/dwm-migrate-update-center-window-rule || \
		echo "  Preserving existing window rules after migration warning."
	@echo "==> Migrating clipboard history configuration..."
	HOME="${USER_HOME}" XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" \
		scripts/dwm-migrate-clipboard-surface || \
		echo "  Preserving existing hotkeys and window rules after migration warning."
	@echo "==> Migrating legacy graphical-session startup..."
	HOME="${USER_HOME}" XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" scripts/migrate-graphical-session.sh
	@echo "==> Installing Meslo font aliases..."
	mkdir -p ${CFG_DIR}/fontconfig/conf.d
	if [ ! -f ${CFG_DIR}/fontconfig/conf.d/50-meslolgs-nerd-font-aliases.conf ]; then \
		{ \
			printf '%s\n' '<?xml version="1.0"?>'; \
			printf '%s\n' '<!DOCTYPE fontconfig SYSTEM "fonts.dtd">'; \
			printf '%s\n' '<fontconfig>'; \
			printf '%s\n' '  <alias>'; \
			printf '%s\n' '    <family>MesloLGS NF</family>'; \
			printf '%s\n' '    <prefer>'; \
			printf '%s\n' '      <family>MesloLGS Nerd Font</family>'; \
			printf '%s\n' '      <family>MesloLGS Nerd Font Mono</family>'; \
			printf '%s\n' '    </prefer>'; \
			printf '%s\n' '  </alias>'; \
			printf '%s\n' '  <alias>'; \
			printf '%s\n' '    <family>MesloLGS Nerd Font</family>'; \
			printf '%s\n' '    <prefer>'; \
			printf '%s\n' '      <family>MesloLGS NF</family>'; \
			printf '%s\n' '      <family>MesloLGS Nerd Font Mono</family>'; \
			printf '%s\n' '    </prefer>'; \
			printf '%s\n' '  </alias>'; \
			printf '%s\n' '  <alias>'; \
			printf '%s\n' '    <family>MesloLGS Nerd Font Mono</family>'; \
			printf '%s\n' '    <prefer>'; \
			printf '%s\n' '      <family>MesloLGS NF</family>'; \
			printf '%s\n' '      <family>MesloLGS Nerd Font</family>'; \
			printf '%s\n' '    </prefer>'; \
			printf '%s\n' '  </alias>'; \
			printf '%s\n' '</fontconfig>'; \
		} > ${CFG_DIR}/fontconfig/conf.d/50-meslolgs-nerd-font-aliases.conf; \
	else \
		echo "  Preserving existing Meslo font alias file."; \
	fi
	fc-cache -f >/dev/null 2>&1 || true
	@echo "==> Fixing user application executable permissions..."
	# Managed data keeps source modes; it may also be the user's Git checkout.
	for dir in config/*/; do \
		b=$$(basename $$dir); \
		if [ "$$b" != agents ] && [ ! -L "${CFG_DIR}/$$b" ]; then \
			find "${CFG_DIR}/$$b" \( -name '*.sh' -o -name '*.py' \) -print0 2>/dev/null | xargs -0 -r chmod +x; \
		fi; \
	done
	@echo "==> Linking agent skills..."
	HOME="${USER_HOME}" XDG_DATA_HOME="${XDG_DATA_HOME}" XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" \
		scripts/dwm-agent link-skills || echo "  Skipping agent skill links."
	@echo "==> Applying initial theme convergence..."
	HOME="${USER_HOME}" XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" scripts/theme-apply.sh
	HOME="${USER_HOME}" XDG_CONFIG_HOME="${XDG_CONFIG_HOME}" XDG_DATA_HOME="${XDG_DATA_HOME}" XDG_STATE_HOME="${XDG_STATE_HOME}" \
		python3 scripts/dwm-desktop-update record-user .
	@echo ""
	@echo "  dwm installed successfully."
	@echo "  Log out and select 'dwm', or start with: startx"
	@echo ""

print-dnf-defaults-helper:
	@printf '%s\n' "${PRIVILEGED_HELPER_DIR}/dwm-dnf-defaults"

uninstall:
	/usr/bin/python3 -I scripts/dwm-desktop-update guard-system-install --destdir "${DESTDIR}" -- $(MAKE) uninstall-files

uninstall-files:
	if [ -f "${DESTDIR}${PRIVILEGED_HELPER_DIR}/dwm-dnf-defaults" ]; then \
		/usr/bin/python3 -I "${DESTDIR}${PRIVILEGED_HELPER_DIR}/dwm-dnf-defaults" uninstall --destdir "${DESTDIR}"; \
	fi
	rm -rf "${DESTDIR}${DATADIR}/themes/"Dwm-*
	rm -f "${DESTDIR}${DATADIR}/qt5ct/colors/"Dwm-*.conf "${DESTDIR}${DATADIR}/qt6ct/colors/"Dwm-*.conf
	rm -f "${DESTDIR}${PREFIX}/bin/dwm" \
		"${DESTDIR}${MANPREFIX}/man1/dwm.1" \
		"${DESTDIR}${XSESSIONSDIR}/dwm.desktop"
	rm -rf \
		"${DESTDIR}${DATADIR}/icons/${CAPITAINE_DARK_THEME}" \
		"${DESTDIR}${DATADIR}/icons/${CAPITAINE_LIGHT_THEME}" \
		"${DESTDIR}${CAPITAINE_LICENSE_DIR}"
	for name in ${INSTALL_COMMAND_NAMES}; do \
		rm -f "${DESTDIR}${PREFIX}/bin/$$name"; \
	done
	rm -f "${DESTDIR}${PRIVILEGED_HELPER_DIR}/dwm-settings-display-root"
	rm -f "${DESTDIR}${PRIVILEGED_HELPER_DIR}/dwm-desktop-update-root"
	rm -f "${DESTDIR}${PRIVILEGED_HELPER_DIR}/dwm-initial-update-root"
	rm -f "${DESTDIR}${PRIVILEGED_HELPER_DIR}/dwm-dnf-defaults"
	rm -f "${DESTDIR}${PREFIX}/share/dwm-titus/desktop-install.json"

release: all
	@work="$$(mktemp -d)"; \
	trap 'rm -rf "$$work"' EXIT; \
	root="$$work/${RELEASE_NAME}"; \
	mkdir -p "$$root" release; \
	install -Dm755 dwm "$$root/dwm"; \
	install -Dm755 dwm-clipboard-observer "$$root/dwm-clipboard-observer"; \
	install -Dm644 scripts/.xinitrc "$$root/.xinitrc"; \
	sed "s|@PREFIX@|${PREFIX}|g" dwm.desktop > "$$root/dwm.desktop"; \
	cp -a assets config scripts "$$root/"; \
	find "$$root" -exec touch -h -d "@${SOURCE_DATE_EPOCH}" {} +; \
	tar --sort=name \
		--mtime="@${SOURCE_DATE_EPOCH}" \
		--owner=0 --group=0 --numeric-owner \
		--format=ustar \
		-C "$$work" -cf - "${RELEASE_NAME}" | gzip -n > "${RELEASE_ARCHIVE}"; \
	echo "==> Created ${RELEASE_ARCHIVE}"

check-shell:
	shellcheck packaging/rpm/build.sh install.sh scripts/dwm-accessibility-settings scripts/dwm-agent scripts/dwm-agent-diagnose scripts/dwm-crash-watch scripts/dwm-hang-event scripts/dwm-default-apps scripts/dwm-diagnostics scripts/dwm-display-profile scripts/dwm-display-setup scripts/dwm-lock scripts/dwm-lock-watch scripts/dwm-keybinds scripts/dwm-panel-settings scripts/dwm-quickshell-launcher scripts/dwm-quickshell-controls scripts/dwm-quickshell-controlcenter scripts/dwm-quickshell-network scripts/dwm-quickshell-pointer scripts/dwm-quickshell-state scripts/dwm-quickshell-version-check scripts/dwm-settings scripts/dwm-settings-appearance scripts/dwm-settings-font scripts/dwm-settings-personalization scripts/dwm-settings-wallpaper scripts/dwm-wallpaper-cycle scripts/dwm-settings-theme scripts/dwm-settings-provider scripts/dwm-session-launch scripts/dwm-status scripts/dwm-system-health scripts/dwm-terminal scripts/dwm-xdg-autostart scripts/dwm-xsettings scripts/dwm-install-ai-agent scripts/install-herdr scripts/quickshell-qmllint scripts/run-tests scripts/run-tests-podman scripts/webapp-launch scripts/*.sh tests/*.sh

check-format:
	shfmt -d packaging/rpm/build.sh install.sh scripts/dwm-accessibility-settings scripts/dwm-agent scripts/dwm-agent-diagnose scripts/dwm-crash-watch scripts/dwm-hang-event scripts/dwm-default-apps scripts/dwm-diagnostics scripts/dwm-display-profile scripts/dwm-display-setup scripts/dwm-lock scripts/dwm-lock-watch scripts/dwm-keybinds scripts/dwm-panel-settings scripts/dwm-quickshell-launcher scripts/dwm-quickshell-controls scripts/dwm-quickshell-controlcenter scripts/dwm-quickshell-network scripts/dwm-quickshell-pointer scripts/dwm-quickshell-state scripts/dwm-quickshell-version-check scripts/dwm-settings scripts/dwm-settings-appearance scripts/dwm-settings-font scripts/dwm-settings-personalization scripts/dwm-settings-wallpaper scripts/dwm-wallpaper-cycle scripts/dwm-settings-theme scripts/dwm-settings-provider scripts/dwm-session-launch scripts/dwm-status scripts/dwm-system-health scripts/dwm-terminal scripts/dwm-xdg-autostart scripts/dwm-xsettings scripts/dwm-install-ai-agent scripts/install-herdr scripts/quickshell-qmllint scripts/run-tests scripts/run-tests-podman scripts/webapp-launch scripts/*.sh tests/*.sh

check-timesync:
	tests/test-timesync.sh

check-session-guards:
	tests/test-autostart.sh
	tests/test-autostop.sh

check-session-migration:
	tests/test-graphical-session-migration.sh

check-webapp-launch:
	tests/test-webapp-launch.sh

check-screenshot:
	tests/test-dwm-screenshot.sh

check-release-helper:
	tests/test-release-helper.sh

check-xvfb-runtime: all
	tests/test-xvfb-runtime.sh

check-build-config:
	tests/test-configure-build.sh

check-dev-sync-install:
	tests/test-dev-sync-install.sh

check-terminal:
	tests/test-image-user-defaults.sh
	tests/test-dwm-terminal.sh

check-gearlever-install:
	tests/test-install-gearlever.sh

check-herdr-install:
	tests/test-install-herdr.sh

check-lock:
	tests/test-dwm-lock.sh

check-default-apps:
	tests/test-dwm-default-apps.sh

check-xdg-autostart:
	tests/test-dwm-xdg-autostart.sh

check-display-profile:
	tests/test-dwm-display-profile.sh

check-display-setup:
	tests/test-dwm-display-setup.sh

check-diagnostics:
	tests/test-dwm-diagnostics.sh

check-status:
	tests/test-dwm-status.sh

check-monitor-tags:
	tests/test-monitor-tag-switching.sh

check-clipboard: dwm-clipboard-observer
	python3 tests/test-clipboard-migration.py
	python3 tests/test-clipboard-runtime.py
	python3 tests/test-clipboard-end-to-end.py
check-calendar-weather: all
	$(call run_managed_test,python3 tests/test-weather.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24" python3 tests/test-calendar-weather.py)
check-titlebars: all
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24" python3 tests/test-titlebars.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24 -screen 1 800x600x24 +xinerama" python3 tests/test-titlebars.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x1600x24" python3 tests/test-titlebars-vertical.py)
check-layout-settings: all
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24" python3 tests/test-layout-settings.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24 -screen 1 800x600x24 +xinerama" python3 tests/test-layout-settings.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24" python3 tests/test-layout-capabilities.py)
check-window-overview: all
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24" python3 tests/test-window-overview.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24 -screen 1 800x600x24 +xinerama" python3 tests/test-window-overview.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a -s "-screen 0 1280x800x24" python3 tests/test-window-overview-feedback.py)

check-keyboard-layout: all
	python3 tests/test-keyboard-refresh.py
	tests/test-keyboard-layout-xvfb.sh
	tests/test-keyboard-layout-panel-xvfb.sh

check-quickshell-launcher:
	tests/test-quickshell-launcher.sh

check-quickshell-network:
	tests/test-quickshell-network.sh
	python3 tests/test-hidden-network-model.py

check-quickshell-connectivity:
	tests/test-quickshell-connectivity.sh

check-quickshell-controls:
	tests/test-quickshell-controls.sh

check-quickshell-audio:
	tests/test-quickshell-audio.sh

check-quickshell-controlcenter:
	tests/test-quickshell-controlcenter.sh

check-quickshell-power-backend:
	tests/test-quickshell-power-backend.sh

check-quickshell-power-model:
	tests/test-quickshell-power-model.sh

check-quickshell-power: check-quickshell-power-backend check-quickshell-power-model

check-quickshell-session-actions:
	tests/test-quickshell-session-actions.sh

check-quickshell-defaults-model:
	tests/test-quickshell-defaults-model.sh

check-ai-assist:
	$(call run_managed_test,python3 tests/test-ai-assist.py)

check-notification-actions-xvfb: all
	$(call run_managed_test,python3 tests/test-notification-actions-xvfb.py)

check-ai-assist-xvfb: all
	$(call run_managed_test,python3 tests/test-ai-assist-xvfb.py)

check-quickshell-agent-settings:
	tests/test-quickshell-agent-settings.sh

check-quickshell-appearance-model:
	tests/test-quickshell-appearance-model.sh

check-quickshell-design-system:
	tests/test-quickshell-design-system.sh

check-quickshell-large-surfaces:
	tests/test-quickshell-large-surfaces.sh
	tests/test-quickshell-health-category-badges.sh

check-quickshell-large-surfaces-xvfb: all
	status=0; tests/test-quickshell-large-surfaces-xvfb.sh || status=$$?; \
		if [ "$$status" -eq 77 ]; then exit 0; fi; \
		exit "$$status"

check-quickshell-panel-menus: dwm
	tests/test-quickshell-panel-menus.sh
	dbus-run-session -- xvfb-run -a /usr/bin/python3 tests/test-panel-popup.py

check-quickshell-panel-settings:
	tests/test-quickshell-panel-settings.sh

check-update-center-settings:
	tests/test-update-center-settings.sh

check-accessibility:
	tests/test-dwm-accessibility-settings.sh
	tests/test-quickshell-accessibility.sh

check-quickshell-command-menu:
	tests/test-quickshell-command-menu.sh

check-quickshell-notifications:
	tests/test-quickshell-notifications.sh

check-quickshell-tray:
	tests/test-quickshell-tray.sh

check-cursor-reload:
	xvfb-run -a /usr/bin/python3 tests/test-cursor-reload.py

check-quickshell-health-xvfb:
	tests/test-quickshell-health-xvfb.sh

check-quickshell-settings-responsiveness-xvfb:
	tests/test-quickshell-settings-responsiveness-xvfb.sh

check-quickshell-qml:
	scripts/quickshell-qmllint --root config/quickshell

check-system-health:
	tests/test-system-health.sh

check-update-center:
	/usr/bin/python3 tests/test-update-center.py

check-update-center-terminal:
	/usr/bin/python3 tests/test-update-center-terminal.py

check-update-center-window-rule:
	tests/test-update-center-window-rule.sh
	/usr/bin/python3 tests/test-update-center-window-rule-migration.py

check-quickshell-update-center-model:
	tests/test-quickshell-update-center-model.sh

check-quickshell-update-center:
	tests/test-quickshell-update-center.sh

check-quickshell-update-center-xvfb: all
	xvfb-run -a -s "-screen 0 640x480x24" /usr/bin/python3 tests/test-quickshell-update-center-xvfb.py

check-system-management:
	/usr/bin/python3 tests/test-system-management.py

check-quickshell-system-management: all
	tests/test-quickshell-system-management.sh
	status=0; tests/test-quickshell-system-management-xvfb.sh || status=$$?; \
		if [ "$$status" -eq 77 ]; then exit 0; fi; \
		exit "$$status"

check-settings:
	tests/test-settings.sh
	tests/test-settings-input.sh
	python3 tests/test-display-profiles.py

check-appearance:
	tests/test-dwm-settings-appearance.sh
	tests/test-dwm-settings-appearance-inventory.sh
	tests/test-dwm-settings-font.sh
	tests/test-dwm-settings-personalization.sh
	tests/test-dwm-settings-wallpaper.sh
	tests/test-dwm-settings-theme.sh
	tests/test-dwm-xsettings.sh

check-phase5-optional-components:
	tests/test-dwm-settings-appearance.sh
	tests/test-dwm-settings-appearance-inventory.sh
	tests/test-dwm-settings-personalization.sh
	tests/test-dwm-settings-wallpaper.sh
	tests/test-quickshell-appearance-model.sh
	tests/test-quickshell-controlcenter.sh

check-quickshell-settings-xvfb: all
	tests/test-quickshell-settings-xvfb.sh
	DWM_SETTINGS_TEST_SCREEN_GEOMETRY=1024x768x24 \
		DWM_SETTINGS_EXPECTED_WINDOW_WIDTH=1024 DWM_SETTINGS_EXPECTED_WINDOW_HEIGHT=768 \
		DWM_SETTINGS_GEOMETRY_ONLY=1 DWM_SETTINGS_POWER_CPU_SECONDS=0 \
		tests/test-quickshell-settings-xvfb.sh

check-lightdm-config:
	tests/test-lightdm-config.sh

check-kickstart:
	for ks in dwm-fedora.ks dwm-fedora-nvidia.ks; do \
		ksvalidator "$$ks"; \
		awk 'BEGIN { bad = 0 } \
			/^[[:space:]]*#/ { next } \
			/(^user[[:space:]]|^rootpw[[:space:]]|--hostname=|\/home\/titus|America\/Chicago|^initial-setup$$|^firstboot[[:space:]]+--enable)/ { \
				print "Personal kickstart default remains in '"$$ks"': " $$0 > "/dev/stderr"; \
				bad = 1; \
			} \
			END { exit bad }' "$$ks"; \
		grep -Fqx 'firstboot --disable' "$$ks"; \
	done
	tests/test-kickstart-variants.sh
	$(MAKE) check-fedora-iso-builder

check-fedora-iso-builder:
	/usr/bin/python3 tests/test-image-packagekit.py
	tests/test-fedora-iso-builder.sh

check-fedora-platform:
	@$(call run_managed_test,tests/test-fedora-platform.sh)

check-fedora-packages:
	tests/test-package-provider-policy.sh
	tests/test-fedora-packages.sh

check-install: check-install-manifest

check-install-manifest: all
	python3 scripts/generate-app-themes.py --check
	@set -eu; \
	stage="$$(mktemp -d)"; \
	before="$$(mktemp)"; \
	after="$$(mktemp)"; \
	actual="$$(mktemp)"; \
	expected="$$(mktemp)"; \
	trap 'rm -rf "$$stage" "$$before" "$$after" "$$actual" "$$expected"' EXIT; \
	install -Dm644 /dev/null "$$stage/pre-existing"; \
	find "$$stage" \( -type f -o -type l \) -printf '%P\n' | sort > "$$before"; \
	$(MAKE) install-system \
		DESTDIR="$$stage" PREFIX=/usr XSESSIONSDIR=/usr/share/xsessions; \
	{ \
		printf '%s\n' \
			pre-existing \
			usr/bin/dwm \
			usr/libexec/dwm-titus/dwm-settings-display-root \
			usr/libexec/dwm-titus/dwm-desktop-update-root \
			usr/libexec/dwm-titus/dwm-initial-update-root \
			usr/libexec/dwm-titus/dwm-dnf-defaults \
			usr/share/dwm-titus/desktop-install.json \
			usr/share/man/man1/dwm.1 \
			usr/share/xsessions/dwm.desktop; \
		for name in ${INSTALL_COMMAND_NAMES}; do \
			printf 'usr/bin/%s\n' "$$name"; \
		done; \
		for theme in assets/themes/Dwm-*; do \
			find "$$theme" -type f -printf "usr/share/themes/$$(basename "$$theme")/%P\n"; \
			for backend in qt5ct qt6ct; do \
				printf 'usr/share/%s/colors/%s.conf\n' "$$backend" "$$(basename "$$theme")"; \
			done; \
		done; \
		find "assets/cursors/${CAPITAINE_DARK_THEME}" \
			\( -type f -o -type l \) \
			-printf 'usr/share/icons/${CAPITAINE_DARK_THEME}/%P\n'; \
		find "assets/cursors/${CAPITAINE_LIGHT_THEME}" \
			\( -type f -o -type l \) \
			-printf 'usr/share/icons/${CAPITAINE_LIGHT_THEME}/%P\n'; \
		printf '%s\n' \
			usr/share/licenses/dwm-titus/capitaine-cursors/COPYING; \
	} | sort > "$$expected"; \
	find "$$stage" \( -type f -o -type l \) -printf '%P\n' | sort > "$$actual"; \
	cmp "$$expected" "$$actual"; \
	for name in dwm ${INSTALL_COMMAND_NAMES}; do \
		test -x "$$stage/usr/bin/$$name"; \
	done; \
	test -x "$$stage/usr/libexec/dwm-titus/dwm-settings-display-root"; \
	grep -Fqx 'Exec=/usr/bin/dwm' \
		"$$stage/usr/share/xsessions/dwm.desktop"; \
	test -f "$$stage/usr/share/icons/${CAPITAINE_DARK_THEME}/cursors/default"; \
	test -f "$$stage/usr/share/icons/${CAPITAINE_LIGHT_THEME}/cursors/default"; \
	$(MAKE) uninstall \
		DESTDIR="$$stage" PREFIX=/usr XSESSIONSDIR=/usr/share/xsessions; \
	find "$$stage" \( -type f -o -type l \) -printf '%P\n' | sort > "$$after"; \
	cmp "$$before" "$$after"; \
	echo "==> Install manifest and uninstall symmetry validated."

check-install-preservation:
	tests/test-install-state-isolation.sh

check-desktop-update: dwm
	@python3 tests/test-desktop-update-sandbox.py
	python3 tests/test-desktop-update.py
	python3 tests/test-dependency-repair-launchers.py
	tests/test-check-deps-interactive.sh
	tests/test-desktop-update-ui.sh
	dbus-run-session -- xvfb-run -a /usr/bin/python3 tests/test-desktop-update-progress.py
	dbus-run-session -- xvfb-run -a /usr/bin/python3 tests/test-desktop-update-focus.py

check-test-runner:
	@$(call run_managed_test,tests/test-run-tests.sh)

check-test-runner-podman:
	@$(call run_managed_test,tests/test-run-tests-podman.sh)

release-check: all
	@set -eu; \
	first="$$(mktemp)"; \
	listing="$$(mktemp)"; \
	trap 'rm -f "$$first" "$$listing"' EXIT; \
	$(MAKE) release; \
	test -f "${RELEASE_ARCHIVE}"; \
	cp "${RELEASE_ARCHIVE}" "$$first"; \
	$(MAKE) release; \
	cmp "$$first" "${RELEASE_ARCHIVE}"; \
	tar -tzf "${RELEASE_ARCHIVE}" > "$$listing"; \
	grep -Fqx '${RELEASE_NAME}/dwm' "$$listing"; \
	grep -Fqx '${RELEASE_NAME}/dwm.desktop' "$$listing"; \
	grep -Fqx '${RELEASE_NAME}/.xinitrc' "$$listing"; \
	grep -Fqx '${RELEASE_NAME}/config/' "$$listing"; \
	grep -Fqx '${RELEASE_NAME}/scripts/' "$$listing"; \
	grep -Fqx '${RELEASE_NAME}/assets/' "$$listing"; \
	if grep -Eq '(^|/)config\.h$$|\.o$$' "$$listing"; then \
		echo "Release archive contains local configuration or object files." >&2; \
		exit 1; \
	fi; \
	tar -xOzf "${RELEASE_ARCHIVE}" '${RELEASE_NAME}/dwm.desktop' | \
		grep -Fqx 'Exec=${PREFIX}/bin/dwm'; \
	echo "==> Release archive validated."

check-picom:
	$(call run_managed_test,python3 tests/test-picom.py)

check-picom-xvfb:
	$(call run_managed_test,python3 tests/test-picom-xvfb.py)

check-app-themes:
	$(call run_managed_test,xvfb-run -a python3 tests/test-app-themes.py)

check-initial-update:
	$(call run_managed_test,python3 tests/test-dnf-defaults.py)
	$(call run_managed_test,python3 tests/test-initial-update.py)
	$(call run_managed_test,dbus-run-session -- xvfb-run -a /usr/bin/python3 tests/test-initial-update-ui.py)

check: check-picom check-picom-xvfb
	$(MAKE) check-initial-update
	$(MAKE) check-app-themes
	$(MAKE) check-desktop-update
	$(MAKE) clean
	$(MAKE) all
	$(MAKE) check-timesync
	$(MAKE) check-shell
	$(MAKE) check-format
	$(MAKE) check-build-config
	$(MAKE) check-fedora-platform
	$(MAKE) check-dev-sync-install
	$(MAKE) check-default-apps
	$(MAKE) check-xdg-autostart
	$(MAKE) check-diagnostics
	$(MAKE) check-status
	$(MAKE) check-display-profile
	$(MAKE) check-display-setup
	$(MAKE) check-monitor-tags
	$(MAKE) check-clipboard
	$(MAKE) check-clipboard-observer
	$(MAKE) check-keyboard-layout
	$(MAKE) check-titlebars
	$(MAKE) check-layout-settings
	$(MAKE) check-window-overview
	$(MAKE) check-quickshell-launcher
	$(MAKE) check-quickshell-controls
	$(MAKE) check-quickshell-audio
	$(MAKE) check-quickshell-controlcenter
	$(MAKE) check-quickshell-power-backend
	$(MAKE) check-quickshell-power-model
	$(MAKE) check-quickshell-session-actions
	$(MAKE) check-quickshell-defaults-model
	$(MAKE) check-quickshell-agent-settings
	$(MAKE) check-ai-assist
	$(MAKE) check-ai-assist-xvfb
	$(MAKE) check-notification-actions-xvfb
	$(MAKE) check-quickshell-appearance-model
	$(MAKE) check-quickshell-settings-xvfb
	$(MAKE) check-quickshell-settings-responsiveness-xvfb
	$(MAKE) check-quickshell-design-system
	$(MAKE) check-quickshell-large-surfaces
	$(MAKE) check-quickshell-large-surfaces-xvfb
	$(MAKE) check-quickshell-panel-menus
	$(MAKE) check-quickshell-panel-settings
	$(MAKE) check-calendar-weather
	$(MAKE) check-update-center-settings
	$(MAKE) check-update-center
	$(MAKE) check-update-center-terminal
	$(MAKE) check-update-center-window-rule
	$(MAKE) check-quickshell-update-center-model
	$(MAKE) check-quickshell-update-center
	$(MAKE) check-quickshell-update-center-xvfb
	$(MAKE) check-accessibility
	$(MAKE) check-quickshell-command-menu
	$(MAKE) check-quickshell-qml
	$(MAKE) check-quickshell-notifications
	$(MAKE) check-quickshell-tray
	$(MAKE) check-cursor-reload
	$(MAKE) check-system-health
	$(MAKE) check-system-management
	$(MAKE) check-quickshell-system-management
	$(MAKE) check-settings
	$(MAKE) check-appearance
	$(MAKE) check-quickshell-network
	$(MAKE) check-quickshell-connectivity
	$(MAKE) check-terminal
	$(MAKE) check-gearlever-install
	$(MAKE) check-herdr-install
	$(MAKE) check-lock
	$(MAKE) check-session-guards
	$(MAKE) check-session-migration
	$(MAKE) check-webapp-launch
	$(MAKE) check-screenshot
	$(MAKE) check-release-helper
	$(MAKE) check-kickstart
	$(MAKE) check-fedora-packages
	$(MAKE) check-install
	$(MAKE) check-install-preservation
	$(MAKE) check-test-runner
	$(MAKE) check-test-runner-podman
	$(MAKE) check-lightdm-config
	$(MAKE) release-check

.PHONY: check-update-center check-update-center-terminal check-update-center-window-rule check-quickshell-update-center-model check-quickshell-update-center check-quickshell-update-center-xvfb print-dnf-defaults-helper check-initial-update install-files install-user-files install-system-files clean all check check-desktop-update check-picom check-picom-xvfb check-accessibility check-appearance check-phase5-optional-components check-build-config check-build-deps check-default-apps check-xdg-autostart check-dev-sync-install \
	check-cursor-reload \
	check-test-runner \
	check-test-runner-podman \
	check-update-center-settings \
	check-display-profile check-display-setup check-fedora-iso-builder check-fedora-packages check-fedora-platform check-format check-install \
	check-gearlever-install check-herdr-install check-install-manifest check-install-preservation check-kickstart check-lock \
	check-timesync check-session-guards check-session-migration check-screenshot check-release-helper check-shell check-webapp-launch check-diagnostics check-status check-system-health check-system-management check-quickshell-system-management check-settings \
	check-quickshell-launcher check-quickshell-controls check-quickshell-audio check-quickshell-controlcenter check-quickshell-power check-quickshell-power-backend check-quickshell-power-model check-quickshell-session-actions check-quickshell-defaults-model check-quickshell-agent-settings check-quickshell-appearance-model check-quickshell-design-system check-quickshell-large-surfaces check-quickshell-large-surfaces-xvfb check-quickshell-panel-menus check-quickshell-panel-settings check-quickshell-command-menu check-quickshell-notifications check-quickshell-tray check-quickshell-health-xvfb check-quickshell-settings-xvfb check-quickshell-settings-responsiveness-xvfb check-quickshell-network check-quickshell-connectivity check-quickshell-qml check-lightdm-config check-terminal check-xvfb-runtime check-keyboard-layout install install-system install-user \
	install-cursors install-app-themes check-app-themes native release release-check uninstall uninstall-files

.PHONY: check-clipboard
.PHONY: check-clipboard-observer

.PHONY: check-ai-assist check-ai-assist-xvfb check-notification-actions-xvfb

.PHONY: check-calendar-weather
.PHONY: check-titlebars
.PHONY: check-layout-settings
.PHONY: check-window-overview
