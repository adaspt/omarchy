#!/usr/bin/env bash
# ThinkPad P14s Gen 4 on Omarchy only. Run it first, straight after installing Omarchy, then restart. Safe to run again any time.
#   - NVIDIA RTX A500 switched off, as it is defective. Omarchy installs its driver, so that comes off too
#   - USB controllers can't wake it from suspend, as they kept waking it
#   - xe graphics driver instead of i915, which caused problems
set -euo pipefail

REPO_DIR=$(dirname "$(readlink -f "$0")")
OMARCHY_BIN=${OMARCHY_PATH:-/usr/share/omarchy}/bin

die() { echo "$*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "Run this as your normal user, not root."
[[ $(</sys/class/dmi/id/product_name) == 21HF* ]] || die "This isn't a ThinkPad P14s Gen 4 (machine type 21HF)."
[[ -d $REPO_DIR/config/lenovo ]] || die "Run it from the repo: ~/Projects/personal/omarchy/1-lenovo.sh"
[[ -x $OMARCHY_BIN/omarchy-boot-rebuild ]] || die "Omarchy isn't installed."

restart=0 rebuild=0

# install_file PATH: copies config/lenovo/PATH to /PATH. False when /PATH was already the same
install_file() {
    cmp -s "$REPO_DIR/config/lenovo/$1" "/$1" && return 1
    echo "Installing /$1"
    sudo install -Dm644 "$REPO_DIR/config/lenovo/$1" "/$1" || die "Couldn't install /$1"
}

# remove_file PATH: false when /PATH wasn't there
remove_file() {
    [[ -e $1 ]] || return 1
    echo "Removing $1"
    sudo rm -f "$1"
}

# The installer makes one from the username and model (adas-lenovo-thinkpadp14s) and only shows
# it on its review screen. Omarchy's command also moves Chromium browsers' profile locks, which
# name the hostname, to the new one: with a lock naming another host, Chrome quits at once.
if [[ $(hostnamectl hostname) != adas-lenovo ]]; then
    echo "==> Naming it adas-lenovo"
    omarchy setup hostname adas-lenovo
fi

# Both take effect at boot. The modconf hook copies the blacklist into the boot image, so it needs a rebuild.
# Once udev removes the card, omarchy-hw-nvidia finds no NVIDIA GPU, so Hyprland and Omarchy's
# migrations stop setting it up.
echo "==> Switching off the NVIDIA GPU"
if install_file etc/udev/rules.d/00-remove-nvidia.rules; then restart=1; fi
if install_file etc/modprobe.d/blacklist-nvidia.conf; then rebuild=1; fi

# Omarchy's installer (install/hardware/nvidia.sh) loads the driver in the boot image, which the
# blacklist doesn't stop, and turns on its modesetting. nvidia-utils stays: Hyprland depends on it.
echo "==> Removing the NVIDIA driver Omarchy installed"
if remove_file /etc/mkinitcpio.conf.d/nvidia.conf; then rebuild=1; fi
remove_file /etc/modprobe.d/nvidia.conf || true
installed=$(pacman -Qq linux-omarchy-nvidia-open libva-nvidia-driver nvidia-container-toolkit 2>/dev/null || true)
if [[ -n $installed ]]; then
    sudo "$OMARCHY_BIN/omarchy-pkg-drop" $installed
    restart=1
fi

# A udev rule sets it to disabled at boot; this does it now. Not the old tmpfiles.d entry, which
# wrote XHCI to /proc/acpi/wakeup: that toggles it, and pacman reruns every tmpfiles.d entry
# after upgrades such as systemd's, which turned it back on.
echo "==> Stopping USB from waking it from suspend"
remove_file /etc/tmpfiles.d/disable-wakeup.conf || true
install_file etc/udev/rules.d/90-usb-no-wakeup.rules || true
wakeup=/sys/bus/pci/devices/0000:00:14.0/power/wakeup
[[ $(<"$wakeup") == disabled ]] || echo disabled | sudo tee "$wakeup" >/dev/null

# xe binds to GPUs older than Lunar Lake only when forced, and i915 has to let go of the device.
# omarchy-boot-cmdline puts the arguments in the boot loader's drop-in (/etc/cmdline.d/xe.conf
# on systemd-boot), which the boot image picks up when rebuilt.
# Back to i915: sudo omarchy-boot-cmdline unset xe && sudo omarchy-boot-rebuild
echo "==> Switching the Intel GPU to the xe driver"
device_id=""
for dev in /sys/bus/pci/devices/*; do
    if [[ $(<"$dev/vendor") == 0x8086 && $(<"$dev/class") == 0x03* ]]; then
        device_id=$(<"$dev/device")
        device_id=${device_id#0x}
        break
    fi
done
[[ -n $device_id ]] || die "No Intel GPU found."
cmdline="i915.force_probe=!$device_id xe.force_probe=$device_id"
if [[ $("$OMARCHY_BIN/omarchy-boot-cmdline" get xe 2>/dev/null) != "$cmdline" ]]; then
    echo "Setting the kernel arguments: $cmdline"
    sudo "$OMARCHY_BIN/omarchy-boot-cmdline" set xe $cmdline
    rebuild=1
fi

if (( rebuild )); then
    echo "==> Rebuilding the boot images"
    sudo "$OMARCHY_BIN/omarchy-boot-rebuild"
    restart=1
fi

echo
if (( restart )); then
    echo "Done. Restart, then check: lspci -k -d 8086::0300 shows 'Kernel driver in use: xe',"
    echo "and lspci -d 10de: shows nothing."
else
    echo "Done. Nothing changed."
fi
