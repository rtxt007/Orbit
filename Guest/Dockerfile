FROM alpine:3.25.0@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc
RUN apk add --no-cache linux-virt mkinitfs openrc e2fsprogs xorg-server xf86-video-fbdev xf86-input-libinput \
    mesa-dri-gallium openbox firefox-esr xterm dbus dbus-x11 font-dejavu python3 sudo \
    && adduser -D -s /bin/sh orbit && addgroup orbit video && addgroup orbit input \
    && passwd -l root
RUN apk add --no-cache eudev eudev-openrc
COPY orbit_guest.py /usr/local/bin/orbit_guest.py
COPY orbit-agent.init /etc/init.d/orbit-agent
COPY desktop.start /etc/local.d/desktop.start
COPY Welcome.html /home/orbit/Welcome.html
RUN chmod +x /etc/init.d/orbit-agent /etc/local.d/desktop.start \
    && mkdir -p /home/orbit/.config/openbox \
    && printf 'xterm &\nfirefox-esr file:///home/orbit/Welcome.html &\n' > /home/orbit/.config/openbox/autostart \
    && chown -R orbit:orbit /home/orbit \
    && printf 'auto lo\niface lo inet loopback\nauto eth0\niface eth0 inet dhcp\n' > /etc/network/interfaces \
    && printf 'virtio_console\nvirtio_gpu\nevdev\n' > /etc/modules \
    && rc-update add devfs sysinit && rc-update add procfs sysinit && rc-update add sysfs sysinit \
    && rc-update add udev sysinit && rc-update add udev-trigger sysinit && rc-update add udev-settle sysinit \
    && rc-update add fsck boot && rc-update add root boot && rc-update add localmount boot \
    && rc-update add modules boot && rc-update add bootmisc boot && rc-update add hostname boot \
    && rc-update add networking default && rc-update add dbus default && rc-update add local default \
    && rc-update add orbit-agent default \
    && kernel="$(ls /lib/modules | head -1)" && mkinitfs -F 'base virtio ext4' "$kernel" \
    && apk info -vv > /guest-packages.txt
