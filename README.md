![Vocum](resources/vocum-header.png)

# Vocum

Vocum turns a physical microphone into **Vocum Microphone**, a noise-filtered input for calls, recording, and streaming on Linux. A denoiser runs on your NVIDIA GPU, and Silero VAD detects speech on the CPU. Optional echo cancellation stops call audio from your speakers bleeding back into the microphone. Audio stays on your machine, and both models ship with the app.

![Control panel screenshot](resources/preview.png)

## Install

Vocum targets x86-64 CachyOS and Bazzite desktops. You need a working NVIDIA driver with CUDA support for compute capability 5.2 or newer, plus a PipeWire session managed by WirePlumber. Run `nvidia-smi -L` in your desktop terminal to check that the driver sees your GPU.

### Flatpak

On CachyOS or in Bazzite Desktop Mode, install the downloaded bundle from a terminal. Then open **Vocum** from the application menu.

```sh
flatpak install --user ./Vocum-1.1.0-x86_64-v4.flatpak
flatpak run com.iruixos.Vocum --check
```

This build requires an **x86-64-v4 CPU**. On either distribution, run `/lib64/ld-linux-x86-64.so.2 --help` and look for `x86-64-v4 (supported, searched)`. The Flatpak uses the Freedesktop 25.08 runtime and the NVIDIA extension matching your host driver. Flatpak can download these from Flathub. After a driver update, reboot and run `flatpak update` if the CUDA check fails.

Vocum connects to your desktop’s PipeWire socket to read your selected input and publish **Vocum Microphone**. You can check the inputs it sees with `flatpak run com.iruixos.Vocum --list-inputs`. Changes to **At login** go through your desktop’s background portal.

### AppImage

The AppImage requires an **x86-64-v4 CPU** and **glibc 2.43 or later**. Check glibc with `getconf GNU_LIBC_VERSION`. Save the file in the directory where you intend to keep it, then run it from there.

```sh
chmod +x ./Vocum-1.1.0-x86_64-v4.AppImage
./Vocum-1.1.0-x86_64-v4.AppImage --check
./Vocum-1.1.0-x86_64-v4.AppImage
```

For microphone discovery, append `--list-inputs`. On a desktop without FUSE, add `--appimage-extract-and-run` before any Vocum arguments. **At login** saves the absolute AppImage path and remembers whether to use extraction. If you move the file, launch it from its new home and turn **At login** off and back on. When switching package formats, turn off **At login** in the previous copy before enabling it in the new one.

### CachyOS

Download `vocum-1.1.0-1-x86_64.pkg.tar.zst` from the 1.1.0 release assets. Install it from the download directory.

```sh
sudo pacman -U ./vocum-1.1.0-1-x86_64.pkg.tar.zst
```

### Bazzite

In Desktop Mode on a Bazzite NVIDIA image, download the release asset named `vocum-1.1.0.tar.gz`. Build and install the RPM from a host terminal in the download directory.

```sh
tar -xzf vocum-1.1.0.tar.gz
cd vocum-1.1.0
./packaging/rpm/build.sh
rpm-ostree install ./vocum-1.1.0-1.fc*.x86_64.rpm
```

The builder uses Podman to download a Fedora environment matching your host release and build a native RPM. Reboot after installation, then open Vocum from the desktop application menu. Physical Bazzite hardware validation is still pending. Local RPM upgrades are manual. To remove it, run `rpm-ostree uninstall vocum` and reboot. [Bazzite package layering guide](https://docs.bazzite.gg/Installing_and_Managing_Software/rpm-ostree/)

## Set up your microphone

1. Open **Vocum**, select your physical microphone, and click **Start filtering**. The panel shows the GPU name when the filter is ready.
2. In your call or recording app, choose **Vocum Microphone** as the input. If the app was already open, reopen its input-device menu.
3. To hear what others will hear, select headphones as your desktop output and check **Listen to filtered microphone**. While speaking, move **Noise suppression** to 0% to hear the original signal. Raise it until background noise fades and your consonants still sound clear.
4. Uncheck **Listen to filtered microphone** to end playback. Your calling app keeps receiving the filtered audio.

**Hide to tray** keeps Vocum running on desktops with a system tray. **Stop filtering** or closing the window releases the microphone and GPU. Vocum remembers your input and suppression strength. Listening starts off each session.

![Control panel screenshot](resources/preview-systemtray.png)

### Cancel speaker echo

If you take calls on speakers instead of headphones, your microphone also picks up the other people’s voices, and they hear themselves a moment later. Check **Cancel speaker echo** to remove your speaker output from the microphone before the noise filter. It works for any app that plays through your default output.

1. Check **Cancel speaker echo**. You can turn it on or off while filtering, and Vocum remembers your choice.
2. Talk normally while the other side speaks. Vocum learns how sound travels from your speakers to your microphone within a few seconds of their speech, and relearns if you move either one.

Vocum reads your desktop’s default output through a passive capture named **Vocum echo reference**. It does not keep a sleeping output awake. A linear adaptive filter covers up to 250 ms of speaker delay and room echo, and a second stage reduces what remains from speaker distortion. It runs on the CPU, uses about 1% of one core and adds no delay. When you and the other person talk at the same time, your voice passes through.

Echo cancellation pauses while **Listen to filtered microphone** is checked. That playback goes to the same output, and Vocum would treat your own voice as echo. Audio sent to an output other than the default is not cancelled. Headphones remain the most reliable way to avoid echo.

### Startup and appearance

Under **At login**, choose **Don’t start** (the default), **Open Vocum** to open the idle panel, or **Start filtering** to use your saved microphone and strength automatically. If the saved microphone takes time to appear, Vocum waits about 20 seconds before opening the panel for you to choose an input.

The **Theme** selector offers **Dark**, **Retro Terminal**, **Aero**, **Vapourwave**, and **Archmage**. Archmage pairs sapphire panels with teal spellfire, a star field and a faint summoning circle. Its serif face uses EB Garamond when it is installed and falls back to Palatino or Noto Serif. You can switch while filtering, and Vocum remembers your choice. All five themes share the iruixos header with Vocum’s folded V. The footer shows the installed Vocum version. Click the animated **by iruixos** credit to open the project website. [iruixos](https://iruixos.com)

![Control panel screenshot](resources/preview-themes.png)

## What the filter handles

**Noise suppression** controls both denoising and the speech gate. At 100%, the gate fades to silence between phrases. Lower the slider if quiet words get cut off. At 0%, both effects are bypassed while echo cancellation remains independently selectable. The gate adds 10 ms of lookahead at every setting.

Vocum’s 1,089-parameter spectral-mask network estimates how much speech to preserve in each frequency bin. It processes mono audio at 48 kHz in 10 ms steps. It was trained on synthetic English speech mixed with fan noise, hiss, motor hum, and clicks. Competing speakers and music can still come through. Sound from your own speakers is better handled by **Cancel speaker echo**, which runs before the model. The model notes include recorded-speech measurements, training inputs, and commands to reproduce the weights. [Model notes](engine/MODEL.md)

## Troubleshooting

| Symptom | First check |
| --- | --- |
| CUDA fails to start | Run `vocum --check` to exercise the bundled model and see the driver or GPU error. |
| Your physical mic is missing | Run `vocum --list-inputs` in the same desktop session. Reconnect the mic and click **Refresh**. |
| Others still hear themselves | Check that **Cancel speaker echo** is on and **Listen to filtered microphone** is off. Run `wpctl status`: the call should play through the default output (marked `*`) and **Vocum echo reference** should be listed under streams. Give it a few seconds of the other person talking. |
| Your calling app cannot find Vocum | Start filtering, then run `wpctl status` and look for **Vocum Microphone** under sources. For a PulseAudio client, check `pactl list short sources` and the PipeWire PulseAudio service. |

## Build from source

The build uses a C++20 compiler, Rust 1.85 or newer (rustc only), Make, pkg-config, Qt 6, KDE Frameworks 6 (KDBusAddons and KWindowSystem), PipeWire, and GStreamer FFT. On CachyOS, install `base-devel` and the dependencies in `PKGBUILD`. Then build and run the panel from the project directory.

```sh
make -j2
./build/vocum
```

Run `./build.sh` as a regular user to create a CachyOS binary package and matching source package. The Bazzite build script produces a binary RPM and source RPM. Normal builds use the checked-in model weights and CUDA kernel. The model notes include instructions for retraining and rebuilding the kernel.

### Rebuild the portable packages

From the repository or the matching `vocum-1.1.0-portable-source.tar.gz`, use the command for your target.

| Target | Build command | Build environment |
| --- | --- | --- |
| Flatpak using the KDE SDK | `./packaging/flatpak/build.sh` | Flatpak, flatpak-builder and a Flathub remote. The script builds Vocum inside the KDE 6.11 SDK. The resulting package uses the KDE runtime and its CPU baseline. |
| Flatpak using local libraries | `./packaging/flatpak/build-local.py` | Arch or CachyOS with the native build dependencies, Python 3, Flatpak, `rsvg-convert` (librsvg) and the installed Freedesktop 25.08 runtime. This is the recipe used for the v4 bundle. |
| AppImage | `./packaging/appimage/build.py --runtime /path/to/runtime-x86_64` | Arch or CachyOS with the native build dependencies, Python 3.11+, squashfs-tools and an executable standalone x86-64 Type 2 AppImage runtime. [Upstream runtime](https://github.com/AppImage/type2-runtime/releases) |

The local-library builders derive the artifact’s CPU label from the packages they include. Building on a system with a lower CPU baseline and older glibc can widen AppImage compatibility.

## License and credits

The MIT license covers Vocum’s code, model weights, kernel, documentation, and project artwork. Third-party components retain their own licenses. The package installs notices under `/usr/share/licenses/vocum/`. [MIT license](LICENSE) · [Third-party credits](THIRD-PARTY.md)
