Name:           vocom
Version:        1.1.0
Release:        1%{?dist}
Summary:        Native CUDA microphone noise suppression for PipeWire
License:        MIT
URL:            https://iruixos.com
Source0:        %{name}-%{version}.tar.gz
ExclusiveArch:  x86_64

BuildRequires:  gcc-c++
BuildRequires:  rust >= 1.85
BuildRequires:  make
BuildRequires:  pkgconf-pkg-config
BuildRequires:  desktop-file-utils
BuildRequires:  pkgconfig(Qt6Widgets)
BuildRequires:  pkgconfig(Qt6DBus)
BuildRequires:  pkgconfig(Qt6Svg)
BuildRequires:  kf6-kdbusaddons-devel
BuildRequires:  pkgconfig(KF6WindowSystem)
BuildRequires:  pkgconfig(gstreamer-fft-1.0)
BuildRequires:  pkgconfig(libpipewire-0.3)

# The GUI loads the SVG image and icon engine plugins at runtime.
Requires:       qt6-qtsvg
Requires:       pipewire
Requires:       wireplumber

%description
Vocom filters microphone noise on an NVIDIA GPU and publishes the result as a
PipeWire microphone. The desktop control panel supports live monitoring, five
themes and per-user login startup. Filtering uses the CUDA driver provided by
the host's NVIDIA installation.

%prep
%autosetup

%build
%set_build_flags
%make_build VOCOM_VERSION=%{version} PREFIX=%{_prefix} LIBEXECDIR=%{_libexecdir}/%{name}

%install
%make_install VOCOM_VERSION=%{version} PREFIX=%{_prefix} LIBEXECDIR=%{_libexecdir}/%{name}

%check
desktop-file-validate %{buildroot}%{_datadir}/applications/vocom.desktop
test -x %{buildroot}%{_libexecdir}/%{name}/vocom-engine
%{buildroot}%{_bindir}/vocom --help
# Device discovery reaches the installed helper even in a build with no sound server.
reply=$(PIPEWIRE_REMOTE=vocom-rpm-check %{buildroot}%{_bindir}/vocom --list-inputs) || :
echo "$reply" | grep -Eq '"sources":\[|"event":"error"'

%files
%license %{_licensedir}/%{name}/
%doc %{_docdir}/%{name}/
%{_bindir}/vocom
%{_libexecdir}/%{name}/
%{_datadir}/applications/vocom.desktop
%{_datadir}/icons/hicolor/scalable/apps/vocom.svg
