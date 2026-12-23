#!/usr/bin/env bash
# Read-only hardware inventory for the Google Pixelbook (EVE, 2017).
# No privilege escalation, driver loading, playback or writes.
set -u
if [[ ${1:-} == --help ]]; then
    printf 'Usage: bash modern/eve-check.sh\nRead-only EVE hardware and audio inventory.\n'
    exit 0
fi
if [[ $# -ne 0 ]]; then printf 'Unknown arguments.\n' >&2; exit 2; fi
if [[ $(uname -s) != Linux ]]; then
    printf 'STOP: run this on the Linux Pixelbook, not a different host.\n' >&2
    exit 2
fi
read_value() {
    if [[ -r $1 ]]; then cat "$1"; else printf 'unavailable\n'; fi
}
product=$(read_value /sys/class/dmi/id/product_name)
family=$(read_value /sys/class/dmi/id/product_family)
board=$(read_value /sys/class/dmi/id/board_name)
model=$(printf '%s\n%s\n%s\n' "$product" "$family" "$board" | tr '[:upper:]' '[:lower:]')
if ! printf '%s\n' "$model" | grep -qxE 'eve|google_eve|google eve|google pixelbook|pixelbook'; then
    printf 'STOP: EVE board identity not recognized (product=%s, family=%s, board=%s).\n' "$product" "$family" "$board" >&2
    exit 2
fi
section() { printf '\n=== %s ===\n' "$1"; }
probe() {
    if command -v "$1" >/dev/null 2>&1; then "$@" || printf '(probe exited nonzero)\n'; else printf '%s not installed\n' "$1"; fi
}
section 'Platform (no serial numbers)'
printf 'product=%s\nfamily=%s\nboard=%s\n' "$product" "$family" "$board"
printf 'firmware vendor=%s\nfirmware version=%s\n' "$(read_value /sys/class/dmi/id/bios_vendor)" "$(read_value /sys/class/dmi/id/bios_version)"
uname -rm
if [[ -r /etc/os-release ]]; then grep -E '^(ID|VERSION_ID|PRETTY_NAME)=' /etc/os-release || :; fi
section 'Input and backlights'
if [[ -r /proc/bus/input/devices ]]; then grep -E '^N: Name=' /proc/bus/input/devices || :; fi
for path in /sys/class/backlight/* /sys/class/leds/*kbd*; do
    [[ -d $path ]] || continue
    printf '%s: brightness %s / %s\n' "${path##*/}" "$(read_value "$path/brightness")" "$(read_value "$path/max_brightness")"
done
section 'Audio codecs (ACPI)'
for path in /sys/bus/acpi/devices/MX98927:* /sys/bus/acpi/devices/MX98357A:* /sys/bus/acpi/devices/10EC5514:* /sys/bus/acpi/devices/10EC5663:*; do
    [[ -d $path ]] || continue
    printf '%s\n' "${path##*/}"
done
if compgen -G '/sys/bus/acpi/devices/MX98357A:*' >/dev/null; then
    printf 'WARNING: MAX98357A detected; do not bypass speaker protection.\n'
fi
section 'Kernel audio support'
config="/boot/config-$(uname -r)"
if [[ -r $config ]]; then
    grep -E '^(CONFIG_SND_SOC_INTEL_AVS(=|_MACH_(MAX98927|RT5514|RT5663|HDAUDIO)=)|CONFIG_CROS_EC|CONFIG_KEYBOARD_CROS_EC|CONFIG_MOUSE_ELAN_I2C|CONFIG_TOUCHSCREEN_ATMEL_MXT)' "$config" || :
else
    printf 'Kernel config unavailable at %s\n' "$config"
fi
if command -v lsmod >/dev/null 2>&1; then lsmod | grep -E '^(snd_soc_avs|snd_soc_avs_|snd_soc_max98927|snd_soc_rt5514|snd_soc_rt5663|cros_ec|i2c_hid|elan_i2c)' || :; fi
if command -v lspci >/dev/null 2>&1; then lspci -nnk | grep -A3 -iE 'audio device|multimedia audio controller' || :; fi
section 'Audio enumeration only (does not play or record)'
probe aplay -l
probe arecord -l
probe wpctl status
section 'Legacy stack indicators'
for path in /opt/eve-linux-setup /opt/google /usr/local/bin/eve-audio-ctl.py /etc/systemd/system/eve-headphone-jack-listener.service /etc/systemd/system/zram-swap.service; do
    [[ -e $path ]] && printf 'present: %s\n' "$path"
done
printf '\nInventory complete. Hardware function must be tested on EVE; enumeration is not proof.\n'
