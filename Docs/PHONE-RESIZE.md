# Boot-console display resize correction

The first physical-phone guest boot reached Linux with a writable disk, DHCP, the local guest bridge and an xterm window. The native viewer showed a cropped, boot-console-shaped image; Firefox rendering is not yet established on the phone. Private device logs and photos remain outside this source repository.

The viewer previously advertised only raw RFB encoding and retained the initial framebuffer dimensions. Linux can change video mode while booting into Xorg; a client that does not negotiate display resizing can keep showing the old viewport. Version0.1.1/build2 advertises Raw and DesktopSize(-223), validates the resize rectangle, preserves overlapping pixels, and requests a complete frame at the new dimensions before returning an observation. Screen geometry is part of the observation revision, so a resize invalidates old action approvals.

Three new protocol regressions exercise720x400 console ->1280x800 desktop ->640x480 shrink, newly exposed pixels, the signed DesktopSize wire value and invalid/malformed resize rejection. The shared suite passes21 tests on Linux Swift6.2.4. Apple compilation and actual corrected on-phone rendering still need validation for this revision.

Lab now offers **Save computer report** while the computer is ready and the agent is idle. This explicit diagnostic reads process names, X display size, guest memory and bounded startup-log tails, records actual app footprint/thermal state, and saves a uniquely named report locally. It performs no model benchmark and does not modify guest files. The session nonce is redacted. A failed command remains visible in the saved output rather than becoming a successful browser check.

After installing build2 over the existing app, preserve the existing Documents/disk data. Cold-boot the computer and verify the full desktop. In Lab, save the computer report and inspect display dimensions, Firefox process names and desktop startup errors. A Firefox process alone does not prove page rendering; verify the visible browser page and a real input/result separately.

Protocol reference: [RFC6143 DesktopSize](https://www.rfc-editor.org/rfc/rfc6143#section-7.8.2). Only the negotiated DesktopSize extension is accepted; unknown encodings and oversized buffers still fail closed.
