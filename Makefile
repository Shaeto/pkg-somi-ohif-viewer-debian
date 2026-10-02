PACKAGE_OWNER ?= somi
PACKAGE_FOLDER ?= somi
OHIF_VIEWER_VERSION ?= 3.13.12
OHIF_VIEWER_SRC ?= https://github.com/OHIF/Viewers/archive/refs/tags/v3.13.12.tar.gz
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
	cd build/deb/OHIFViewer ; tar -xzf ../../../$(FILENAME) --strip-components=1
	cp -af debian build/deb/OHIFViewer
	cd build/deb/OHIFViewer/debian ; for f in $$(ls -1 package-*.in); do mv -f $$f $$(echo $$f | sed -e "s/^package-/$(PACKAGE_OWNER)-/g") ; done
	cd build/deb/OHIFViewer/debian ; for f in $$(find . -type f -a -name "*.in" -print | sed -e "s/\.in$$//"); do sed -e "s/\$${package_owner}/$(PACKAGE_OWNER)/g" \
	    -e "s/\$${package_folder}/$(PACKAGE_FOLDER)/g" $$f.in > $$f ; rm -f $$f.in ; done
	chmod 755 build/deb/OHIFViewer/debian/rules

deb: sources prepare
	cd build/deb/OHIFViewer ; sudo mk-build-deps -i -r -t "apt-get --no-install-recommends -y"
	cd build/deb/OHIFViewer ; dpkg-buildpackage --build=binary -uc -us -j$(shell nproc) -P$(OHIF_VIEWER_BUILD_PROFILES)

clean:
	rm -f control-stamp
	if [ -e build ] ; then rm -rf build ; fi
	if [ -e $(FILENAME) ] ; then rm -f $(FILENAME) ; fi
