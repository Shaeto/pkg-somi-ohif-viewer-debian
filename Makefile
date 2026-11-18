PACKAGE_OWNER ?= somi
PACKAGE_FOLDER ?= somi
OHIF_VIEWER_VERSION ?= 3.13.13
OHIF_VIEWER_SRC ?= https://github.com/OHIF/Viewers/archive/refs/tags/v3.13.13.tar.gz
FILENAME = SOURCES/$(PACKAGE_OWNER)-ohif-viewer-$(OHIF_VIEWER_VERSION).tar.gz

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
	mkdir -p build/deb/OHIFViewer
	ln -s ../../$(FILENAME) build/deb/$(PACKAGE_OWNER)-ohif-viewer_$(OHIF_VIEWER_VERSION).orig.tar.gz
	cd build/deb/OHIFViewer ; tar --no-same-owner -xzf ../../../$(FILENAME) --strip-components=1
	cp -af debian build/deb/OHIFViewer
	cd build/deb/OHIFViewer/debian ; for f in $$(ls -1 package-*.in); do mv -f $$f $$(echo $$f | sed -e "s/^package-/$(PACKAGE_OWNER)-/g") ; done
	cd build/deb/OHIFViewer/debian ; for f in $$(find . -type f -a -name "*.in" -print | sed -e "s/\.in$$//"); do sed -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_folder}/$(PACKAGE_FOLDER)/g" $$f.in > $$f ; rm -f $$f.in ; done
	chmod 755 build/deb/OHIFViewer/debian/rules

deb: sources prepare
	@echo "=== Запуск установки зависимостей ==="
	@cd build/deb/OHIFViewer && \
	    if sudo mk-build-deps -i -t "apt-get --no-install-recommends -y"; then \
	    echo "=== [УСПЕХ] Зависимости успешно установлены ==="; \
	    echo "Удаляем временный .deb файл..."; \
	    sudo rm -f *build-deps_*_all.deb; \
	else \
	    echo "\n=== [ОШИБКА] Установка завершилась неудачно ==="; \
	    echo "Поиск .deb файла для диагностики..."; \
	    DEB_FILE=$$(ls -t *build-deps_*_all.deb 2>/dev/null | head -n 1); \
	    if [ -z "$$DEB_FILE" ]; then \
		echo "Критическая ошибка: .deb файл не найден в build/deb/OHIFViewer/"; \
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
	cd build/deb/OHIFViewer ; dpkg-buildpackage --build=binary -uc -us -j$(shell nproc) -P$(OHIF_VIEWER_BUILD_PROFILES)

clean:
	rm -f control-stamp
	if [ -e build ] ; then rm -rf build ; fi
	if [ -e $(FILENAME) ] ; then rm -f $(FILENAME) ; fi
