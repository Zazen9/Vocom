# Unreleased changes

The app is now called Vocom. Use `vocom` on the command line or `com.iruixos.Vocom` for Flatpak. Disable startup in the previous app before switching. Settings and login preferences do not transfer automatically.

- Silero voice activity detection fades background sound between phrases. The Noise suppression slider controls both the gate and the CUDA filter. The gate adds 10 ms of lookahead at all settings.
- Cancel speaker echo uses the default playback device as a reference. Echo cancellation pauses during headphone monitoring.
- The Archmage theme joins the four existing themes.

Source builds now require Rust 1.85 or newer. The detector and its weights ship with the engine. Live filtering still requires an NVIDIA GPU and CUDA driver.

## Release verification

Run `make test` for the simulated echo and Rust detector tests. With Python 3 and the alsa-utils recordings installed, run `make test-recordings` for the gate’s speech and noise checks. Run `./tests/packaging.sh` to check the staged installation and RPM source archive.

Before publishing, check the following on NVIDIA-equipped CachyOS and Bazzite desktops.

- Install the native package and each portable format separately. Check `--version`, `--check` and `--list-inputs` for each. Confirm the GPU name and physical microphone.
- Record Vocom Microphone in a calling app at 0% and 100% suppression. Check quiet speech after pauses, the first and last sounds of words, and background noise between phrases.
- With monitoring off, play remote speech through the default speakers. Compare echo cancellation off and on after a few seconds of adaptation. Confirm the far end hears less echo and still hears local speech during simultaneous talking.
- Stop filtering and confirm the virtual microphone disappears. On Bazzite, check the layered RPM after a reboot.
