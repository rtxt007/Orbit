# Actual local guest input evidence

The final Linux QEMU component run visibly passed: `guest-before-input.png` shows the empty controlled field; `guest-after-click.png` shows focus; `guest-after-type.png` shows **copper kite**; `guest-linux-desktop.png` shows **Saved locally: copper kite** after the real button click.

This is actual Firefox inside Linux on Windows Docker, not a mock, iPhone screenshot, AI-driven task, or a benchmark. A reviewer manually graded the pixels; the raw harness JSON deliberately says to inspect the image rather than claiming automated semantic verification. `VISUAL-REVIEW.json` records that grading separately, the event timing and screenshot/source hashes. Browser localStorage reload/persistence was not tested. The separate guest file save/reopen was tested.

Fast input initially left the field empty even with correct pointer coordinates. The final controlled run uses framebuffer readiness, slower pointer/key events and settling. This establishes a workable local component path, not the minimum timing or a reliable phone setting. The native adapter now uses those conservative packet delays; its Apple networking/input path still requires execution.

Boot/Xorg logs include a nonfatal PyXDG autostart warning. Explicit browser and terminal launch work. The baseline rootfs was mounted read-only on the host; QEMU wrote to a disposable overlay. No user files were modified.
