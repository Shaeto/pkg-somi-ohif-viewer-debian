PACKAGE_OWNER ?= somi
PACKAGE_FOLDER ?= somi
OHIF_VIEWER_VERSION ?= 3.13.16
OHIF_VIEWER_SRC ?= https://github.com/OHIF/Viewers/archive/refs/tags/v3.13.16.tar.gz
FILENAME = SOURCES/$(PACKAGE_OWNER)-ohif-viewer-$(OHIF_VIEWER_VERSION).tar.gz

DIST_SUFFIX ?=
DIST_NAME ?= unstable

BUILD_DIR = build/deb/OHIFViewer

BUILD_NPROC ?= 16
REAL_NPROC := $(shell nproc)
# Выбираем минимальное значение между BUILD_NPROC и REAL_NPROC
JOBS := $(shell printf "%s\n%s\n" $(BUILD_NPROC) $(REAL_NPROC) | sort -n | head -n1)

sources: $(FILENAME)
	rm -f control-stamp

$(info Download source from release)
$(FILENAME):
	mkdir -p SOURCES
	@/usr/bin/curl -sSL -o "$(FILENAME)" $(OHIF_VIEWER_SRC)
	tar -tzf $(FILENAME) || rm -f $(FILENAME)

control-stamp: debian/control.in debian/rules.in
	date >control-stamp

prepare: control-stamp
	if [ -e build ] ; then rm -rf build ; fi
	mkdir -p $(BUILD_DIR)
	ln -s ../../$(FILENAME) build/deb/$(PACKAGE_OWNER)-ohif-viewer_$(OHIF_VIEWER_VERSION).orig.tar.gz
	cd $(BUILD_DIR) ; tar --no-same-owner -xzf ../../../$(FILENAME) --strip-components=1
	cp -af debian $(BUILD_DIR)
	cd $(BUILD_DIR)/debian ; for f in $$(ls -1 package-*.in); do mv -f $$f $$(echo $$f | sed -e "s/^package-/$(PACKAGE_OWNER)-/g") ; done
	cd $(BUILD_DIR)/debian ; for f in $$(find . -type f -a -name "*.in" -print | sed -e "s/\.in$$//"); do sed -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_folder}/$(PACKAGE_FOLDER)/g" $$f.in > $$f ; rm -f $$f.in ; done
	chmod 755 $(BUILD_DIR)/debian/rules
	# Модификация версии в копии debian/changelog
	if [ -n "$(DIST_SUFFIX)" ]; then \
	    cd $(BUILD_DIR) && \
	        BASE_VER=$$(dpkg-parsechangelog -S Version) && \
	        sed -i "1s/($${BASE_VER}) [^;]*/($${BASE_VER}~$(DIST_SUFFIX)) $(DIST_NAME)/" debian/changelog; \
	fi

deb: sources prepare
	@echo "=== Запуск установки зависимостей ==="
	@cd $(BUILD_DIR) && \
	    if sudo --preserve-env=DEB_BUILD_PROFILES mk-build-deps -i -t "apt-get --no-install-recommends -y"; then \
	    echo "=== [УСПЕХ] Зависимости успешно установлены ==="; \
	    echo "Удаляем временный .deb файл..."; \
	    sudo rm -f *build-deps_*_all.deb; \
	else \
	    echo "\n=== [ОШИБКА] Установка завершилась неудачно ==="; \
	    echo "Поиск .deb файла для диагностики..."; \
	    DEB_FILE=$$(ls -t *build-deps_*_all.deb 2>/dev/null | head -n 1); \
	    if [ -z "$$DEB_FILE" ]; then \
		echo "Критическая ошибка: .deb файл не найден в $(BUILD_DIR)/"; \
		exit 1; \
	    fi; \
	    echo "Найден файл: $$DEB_FILE"; \
	    echo "\n=== Запуск симуляции установки для выявления конфликтов ==="; \
	    sudo apt-get install ./$$DEB_FILE --no-install-recommends -s || true; \
	    echo "\n=== Список всех требуемых пакетов из метаданных ==="; \
	    dpkg-deb -I ./$$DEB_FILE | grep -E "Depends:|Полагается на:"; \
	    echo "\nВнимание: Файл $$DEB_FILE оставлен для ручного анализа. Удалите его вручную после исправления ошибок."; \
	    exit 1; \
	fi
	@echo "Используем потоков: $(JOBS) (лимит: $(BUILD_NPROC), доступно: $(REAL_NPROC))"
	cd $(BUILD_DIR) ; dpkg-buildpackage --build=binary -uc -us -j$(JOBS)

clean:
	rm -f control-stamp
	if [ -e build ] ; then rm -rf build ; fi
	if [ -e $(FILENAME) ] ; then rm -f $(FILENAME) ; fi
