#!/bin/sh
set -eu
# Runs inside the image-builder container with /output bound to a dedicated host directory.
test -f /output/rootfs.tar
test ! -e /output/rootfs.img
mkdir -p /tmp/orbit-tree /output/GuestBoot
tar -xf /output/rootfs.tar -C /tmp/orbit-tree
rm -f /tmp/orbit-tree/.dockerenv
printf 'nameserver 10.0.2.3\n' > /tmp/orbit-tree/etc/resolv.conf
printf 'orbit\n' > /tmp/orbit-tree/etc/hostname
printf '/dev/vda / ext4 defaults 0 1\n' > /tmp/orbit-tree/etc/fstab
cp /tmp/orbit-tree/boot/vmlinuz-virt /output/GuestBoot/
cp /tmp/orbit-tree/boot/initramfs-virt /output/GuestBoot/
chmod 0644 /output/GuestBoot/vmlinuz-virt /output/GuestBoot/initramfs-virt
cp /tmp/orbit-tree/guest-packages.txt /output/
truncate -s 3G /output/rootfs.img
mkfs.ext4 -F -L orbit-root -d /tmp/orbit-tree /output/rootfs.img
sha256sum /output/rootfs.img /output/GuestBoot/* > /output/SHA256SUMS
gzip -c /output/rootfs.img > /output/rootfs.img.gz
printf 'Rootfs and boot data created. Boot verification remains separate.\n'
