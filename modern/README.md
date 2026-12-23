# Modern Linux on Google Pixelbook EVE (2017) — candidate

Status: **experimental, not hardware-validated**. The existing Ubuntu 19.10 and ChromiumOS 4.4 installer is retained as a historical reference. Do not run `run-ansible.sh` on a modern installation: it builds an obsolete kernel, replaces the sound stack with CRAS, blacklists the stock HDA driver, installs an X11 input driver and changes boot configuration.

## Proposed baseline

- Ubuntu/Kubuntu 26.04 LTS amd64, using its distribution-maintained Linux 7.0 kernel. Keep the distribution kernel and update packages normally.
- Standard existing UEFI firmware (EVE already supports full ROM UEFI). No firmware flashing or security changes are performed by this project.
- Standard libinput; standard desktop key mapping, systemd hwdb and LED/backlight interfaces.
- Intel AVS audio driver, distribution firmware, ALSA UCM and PipeWire/WirePlumber. EVE uses MAX98927 speakers, RT5514 internal microphone and RT5663 headset audio. Do not use an unrelated board's audio configuration.

[Ubuntu kernel release notes](https://documentation.ubuntu.com/release-notes/26.04/changes-since-previous-interim/), [Chrultrabook Linux guide](https://docs.chrultrabook.com/docs/installing/installing-linux.html), [EVE codec clarification](https://github.com/WeirdTreeThing/chromebook-linux-audio/issues/302).

## Stage 1: preserve the old bootable system

Back up the internal installation and keep a tested boot/recovery path. Boot a modern live USB first and test keyboard, touchpad, touchscreen, display brightness, Wi-Fi and suspend. For full audio testing, use a complete modern installation on a separate drive; the current community audio installer explicitly does not support live USB sessions. Confirm the install target and bootloader destination before approving any disk writes. Do not reformat the existing system just to try the new kernel.

## Stage 2: gather evidence

On the existing system and the test installation, run:

```bash
bash modern/eve-check.sh
```

This collects DMI identity (no serial number), OS/kernel, input names, LED/backlight interfaces, codec enumeration, AVS kernel config and audio devices. It doesn't load modules, play audio, record audio, or change your system. A missing optional command is reported, not installed. Review the output before sharing it, especially connected audio-device names.

If a diagnostic tool is absent, on the *test installation* use your package manager to install the appropriate tooling (e.g. `alsa-utils`, `pciutils`, `wireplumber`, `libinput-tools`). Confirm `linux-firmware` and `alsa-ucm-conf` are current for the distro. Keep the normal audio service, not the old CRAS or custom PulseAudio configuration.

## Stage 3: hardware-specific fixes only when required

| Feature | Modern approach | Evidence required |
|---|---|---|
| Keyboard / top row | Stock input, then narrowly matched hwdb mapping if needed | Actual keys and keycodes; no global remap |
| Trackpad / touchscreen | Stock libinput and input driver; add an EVE-specific quirk only if measurable | Cursor, click, gestures and resume |
| Display / keyboard backlight | Stock driver and LED class device; desktop controls | Brightness actually changes, keyboard backlight responds |
| Audio | AVS + compatible DSP firmware/topologies + matching UCM profiles; PipeWire | Enumerated devices plus safe real playback and recording |
| Suspend / tablet mode | Stock platform and input drivers | Several suspend/resume cycles; no unexpected shutdown or drain |

The maintained [chromebook-linux-audio project](https://github.com/WeirdTreeThing/chromebook-linux-audio) lists Ubuntu 26.04 and handles AVS for Google EVE/Kaby Lake. On an already backed-up *test installation*, inspect a local checkout and record its exact revision before running its interactive setup. Review what it installs and ensure the device identity and audio codec match; do not pass force or platform override flags. Never run a remote script piped directly to a shell. The modern path does not vendor third-party firmware or redistribute its blobs. If stock configuration already exposes correct ports, avoid replacing a working stack.

**Speaker safety:** The upstream installer warns explicitly against driving MAX98357A without appropriate limiting. EVE is normally MAX98927; verify the actual hardware using the probe. If the codec or safety state is unknown, leave internal speakers disabled and use headphones/USB/Bluetooth audio while debugging. Do not use raw ALSA playback at high volume or bypass speaker protection. Only test speakers after correct board-specific configuration is established, with low volume.

Recent AVS kernels may rename cards; if ALSA devices enumerate but no desktop profiles appear, compare the actual names with the shipped UCM profiles first. The [upstream UCM project](https://github.com/alsa-project/alsa-ucm-conf) tracks profile issues. Do not unconditionally install an obsolete-name module option or kernel parameter; reproduce the mismatch and check that the parameter is supported before proposing a targeted workaround.

## Acceptance criteria before replacing legacy support

Record actual distro version, kernel, firmware version, AVS and UCM version, and the tested upstream revision if used.

- [ ] Boot and reboot with the distribution kernel, no custom kernel pins.
- [ ] Keyboard including Search, Assistant, top-row brightness/audio keys.
- [ ] Trackpad click, sensitivity, scroll, gestures; touchscreen/tablet orientation.
- [ ] Display and keyboard backlight, including after resume.
- [ ] Wi-Fi, Bluetooth, USB-C charging and USB devices.
- [ ] Internal speakers (only when verified safe), headphones and jack auto-switch, internal mic and headset mic.
- [ ] Multiple suspend/resume cycles, with Wi-Fi and audio restored.
- [ ] Update to a newer distribution kernel, reboot, replay tests; keep previous bootable kernel.
- [ ] No regression on legacy instructions (legacy path stays separate).

Report failures by feature and capture relevant kernel diagnostics, not indiscriminate logs or private data. Never claim a feature works from enumeration alone. Once hardware results are available, package only reproducibly needed changes into a guarded modern installer and test upgrades rather than reintroducing a years-old custom kernel.
