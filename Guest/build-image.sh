#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
output="${1:-build/guest}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
if [ -n "$(find "$output" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
    printf 'Choose an empty output directory; existing guest data is never overwritten.\n' >&2
    exit 1
fi
docker build --platform linux/amd64 --tag orbit-guest:local Guest
container_id="$(docker create orbit-guest:local)"
trap 'docker rm "$container_id" >/dev/null' EXIT
docker export "$container_id" > "$output/rootfs.tar"
mkdir -p "$output/tree" "$output/GuestBoot"
tar -xf "$output/rootfs.tar" -C "$output/tree"
rm -f "$output/tree/.dockerenv"
printf 'nameserver 10.0.2.3\n' > "$output/tree/etc/resolv.conf"
printf 'orbit\n' > "$output/tree/etc/hostname"
printf '/dev/vda / ext4 defaults 0 1\n' > "$output/tree/etc/fstab"
cp "$output/tree/boot/vmlinuz-virt" "$output/GuestBoot/"
cp "$output/tree/boot/initramfs-virt" "$output/GuestBoot/"
chmod 0644 "$output/GuestBoot/vmlinuz-virt" "$output/GuestBoot/initramfs-virt"
cp "$output/tree/guest-packages.txt" "$output/"
truncate -s 3G "$output/rootfs.img"
mkfs.ext4 -F -L orbit-root -d "$output/tree" "$output/rootfs.img"
sha256sum "$output/rootfs.img" "$output/GuestBoot/"* > "$output/SHA256SUMS"
docker image inspect orbit-guest:local --format '{{.Id}}' > "$output/container-image-id.txt"
printf 'Guest data built at %s. Boot/desktop/browser behavior is not yet verified.\n' "$output"
