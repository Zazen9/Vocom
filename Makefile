RUSTC ?= rustc
CXX ?= c++
CXXFLAGS ?= -O2
PKG_CONFIG ?= pkg-config
BUILD ?= build
PREFIX ?= /usr
LIBEXECDIR ?= $(PREFIX)/lib/vocom
VOCOM_VERSION ?= $(shell sed -n 's/^pkgver=//p' PKGBUILD)
RCC ?= $(shell $(PKG_CONFIG) --variable=libexecdir Qt6Core)/rcc
MOC ?= $(shell $(PKG_CONFIG) --variable=libexecdir Qt6Core)/moc
KF6_INCLUDEDIR ?= $(shell $(PKG_CONFIG) --variable=prefix KF6WindowSystem)/include/KF6
engine_relative_path = $(shell realpath -ms --relative-to="$(PREFIX)/bin" "$(LIBEXECDIR)/vocom-engine")
compile = $(CXX) $(CPPFLAGS) $(CXXFLAGS) -std=c++20 -fPIC -Wall -Wextra -I.
gui_libs = Qt6Widgets Qt6DBus Qt6Svg KF6WindowSystem
gui_sources = ui/main.cpp ui/autostart.cpp ui/loginportal.cpp ui/brandcredit.cpp ui/brandheader.cpp ui/instance.cpp ui/theme.cpp
gui_resources = $(BUILD)/qrc_vocom.cpp
gui_moc = $(BUILD)/moc_loginportal.cpp
engine_libs = Qt6Core libpipewire-0.3 gstreamer-fft-1.0
engine_sources = service/main.cpp audio/routing.cpp engine/denoiser.cpp engine/echo.cpp engine/spectrum.cpp

gate_sources = $(wildcard engine/speech-gate/src/*.rs) engine/speech-gate/silero.bin
gate_compile = $(RUSTC) --edition=2024 -O --crate-name vocom_gate engine/speech-gate/src/lib.rs

.PHONY: all install test test-recordings
all: $(BUILD)/vocom $(BUILD)/vocom-engine

$(BUILD):
	mkdir -p "$@"

$(gui_resources): resources/vocom.qrc resources/checkmark.svg resources/vocom.svg resources/brand-cube.svg resources/brand-wordmark.svg resources/vocom-ribbon.png | $(BUILD)
	"$(RCC)" --name vocom "$<" -o "$@"

$(gui_moc): ui/loginportal.hpp | $(BUILD)
	"$(MOC)" "$<" -o "$@"

$(BUILD)/vocom: Makefile PKGBUILD $(gui_sources) $(gui_resources) $(gui_moc) ui/autostart.hpp ui/brandcredit.hpp ui/brandheader.hpp ui/instance.hpp ui/theme.hpp | $(BUILD)
	$(compile) -DVOCOM_VERSION='"$(VOCOM_VERSION)"' -DVOCOM_ENGINE_RELATIVE_PATH='"$(engine_relative_path)"' $(shell $(PKG_CONFIG) --cflags $(gui_libs)) -I"$(KF6_INCLUDEDIR)/KDBusAddons" $(gui_sources) "$(gui_resources)" "$(gui_moc)" $(LDFLAGS) $(shell $(PKG_CONFIG) --libs $(gui_libs)) -lKF6DBusAddons -o "$@"

$(BUILD)/libvocom_gate.a: $(gate_sources) | $(BUILD)
	$(gate_compile) --crate-type staticlib -C panic=abort -o "$@"

$(BUILD)/vocom-engine: $(BUILD)/libvocom_gate.a $(engine_sources) audio/routing.hpp $(wildcard engine/*.hpp) | $(BUILD)
	$(compile) $(shell $(PKG_CONFIG) --cflags $(engine_libs)) $(engine_sources) "$(BUILD)/libvocom_gate.a" $(LDFLAGS) $(shell $(PKG_CONFIG) --libs $(engine_libs)) -ldl -pthread -o "$@"

# The echo canceller runs on the CPU, so its room simulation needs no GPU or audio session.
test: $(BUILD)/test-echo $(BUILD)/test-gate
	"$(BUILD)/test-echo"
	"$(BUILD)/test-gate"

$(BUILD)/test-gate: $(gate_sources) | $(BUILD)
	$(gate_compile) --test -o "$@"

# Optional release check using Python and the system's alsa-utils WAV files.
test-recordings: $(BUILD)/libvocom_gate.so
	python3 tests/recordings.py "$<"

$(BUILD)/libvocom_gate.so: $(gate_sources) | $(BUILD)
	$(gate_compile) --crate-type cdylib -C panic=abort -o "$@"

$(BUILD)/test-echo: tests/echo.cpp engine/echo.cpp engine/spectrum.cpp engine/echo.hpp engine/spectrum.hpp | $(BUILD)
	$(compile) $(shell $(PKG_CONFIG) --cflags gstreamer-fft-1.0) tests/echo.cpp engine/echo.cpp engine/spectrum.cpp $(LDFLAGS) $(shell $(PKG_CONFIG) --libs gstreamer-fft-1.0) -o "$@"

install: all
	install -Dm755 $(BUILD)/vocom "$(DESTDIR)$(PREFIX)/bin/vocom"
	install -Dm755 $(BUILD)/vocom-engine "$(DESTDIR)$(LIBEXECDIR)/vocom-engine"
	install -Dm644 resources/vocom.desktop "$(DESTDIR)$(PREFIX)/share/applications/vocom.desktop"
	install -Dm644 resources/vocom.svg "$(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps/vocom.svg"
	install -Dm644 README.md "$(DESTDIR)$(PREFIX)/share/doc/vocom/README.md"
	install -Dm644 -t "$(DESTDIR)$(PREFIX)/share/doc/vocom" RELEASE_NOTES_*.md
	install -Dm644 -t "$(DESTDIR)$(PREFIX)/share/doc/vocom/resources" resources/vocom-header.png resources/preview.png resources/preview-systemtray.png resources/preview-themes.png
	install -Dm644 PROVENANCE.md "$(DESTDIR)$(PREFIX)/share/doc/vocom/PROVENANCE.md"
	install -Dm644 -t "$(DESTDIR)$(PREFIX)/share/licenses/vocom" LICENSE engine/speech-gate/*-LICENSE THIRD-PARTY.md COPYING.LGPL-3.0 COPYING.GPL-3.0 resources/PipeWire-COPYING resources/FFTW-header-COPYING
	ln -sf ../../licenses/vocom/LICENSE ../../licenses/vocom/THIRD-PARTY.md "$(DESTDIR)$(PREFIX)/share/doc/vocom/"
	install -Dm644 engine/MODEL.md "$(DESTDIR)$(PREFIX)/share/doc/vocom/engine/MODEL.md"
