# iso/

The **archiso profile** that produces the OwneetOS bootable ISO. Derived from archiso's `baseline`
profile (archiso 91), reduced to what a console needs.

## Build and test

```text
tools/build-in-vm tools/build-iso      # builds out/owneetos-YYYY.MM.DD-x86_64.iso (+ .sha256)
tools/build-in-vm 'tools/build-iso --test'   # the test ISO: out/owneetos-test-YYYY.MM.DD-x86_64.iso
vm/test.sh boot --headless             # boots the newest ISO in out/
vm/test.sh wait-serial 'login:'        # waits for the login prompt on the serial console
vm/test.sh screenshot                  # what the screen shows (vm/run/test/screen.png)
```

The build runs only inside the builder VM (it needs root), or in CI.

**In CI** (`.github/workflows/ci.yml`, job `ISO`): a privileged, pinned Arch Linux container runs
[`tools/ci/build-iso`](../tools/ci/build-iso), which builds the packages with plain `makepkg`
(`OWNEET_NO_CHROOT=1`: the throwaway container already is a clean environment) and then the ISO. It
runs only when something that goes into the ISO changed (`iso/`, `packages/`, the build scripts or
the workflow), on demand ("Run workflow" in the Actions tab) and every Monday; otherwise the job
succeeds at once. The ISO is **not published**: distributing it requires the GPL source archive
of the release pipeline ([[legal-compliance]], [[step-7.2-release-pipeline]]). Test ISOs are built
locally with `tools/build-in-vm tools/build-iso`. `tools/build-iso` fails if the ISO is
larger than 2 GiB, the GitHub Releases limit. The ISO version is the date of the last commit, so
rebuilding the same commit gives the same version.

## Package snapshot

Arch packages come from the **Arch Linux Archive snapshot of 2026-10-03** (`pacman.conf`).
Move the date forward only after testing, and record it here. A new snapshot usually brings a new
kernel: kernel modules built by OwneetOS (none in Wave 1: `owneet-xone`
waits in `packages/wave-2/`) are rebuilt by `tools/build-packages` and
must be tested again.

| Snapshot | Kernel | Recorded |
|----------|--------|----------|
| 2026-10-03 | 7.2.8-arch1-2 | 2026-10-04 |

## Measurements

| Date | ISO size | Boot to session (VM) | RAM without UI (VM) | Notes |
|------|----------|----------------------|---------------------|-------|
| 2026-10-04 | 471 MiB | — | — | base system only ([[step-1.1-archiso-profile]]) |
| 2026-10-05 | 1664 MiB | ~13 s (systemd: 9.1 s) | ~235 MiB | hardware support set ([[step-1.5-hardware-support-set]]); NVIDIA user space alone is ~950 MiB installed |
| 2026-10-14 | 2015 MiB | — | — | Brave bundled, not installed (`brave-bin` 194 MiB; every dependency already in the ISO): +192 MiB ([[step-5.0.0-optional-web-apps]]) |
| 2026-10-06 | 1664 MiB | — | ~1.3 GB used on the owner's desktop (RTX 4060), excluding the 1.5 GB image copied to RAM | real hardware, cage + placeholder on the NVIDIA GPU; before `copytoram=n` |

## Choices

| Choice | Why |
|--------|-----|
| **UEFI only**, booted by systemd-boot | [[boot-experience]]; target hardware (last ~10 years) is UEFI. |
| No cloud-init, VM guest tools (VMware, VirtualBox, Hyper-V, QEMU agent) or SSH server | Not needed on a console; less weight, no remote login surface. |
| `/etc/os-release` from `airootfs/` | OwneetOS identity. `pacman.conf` sets `NoExtract = etc/os-release` so Arch's symlink does not replace it; archiso appends `IMAGE_ID` and `IMAGE_VERSION`. |
| **Bundled optional apps** in `/usr/share/owneet/bundled/` | The ISO build puts the packages of `iso/bundled.txt` (`brave-bin`; RetroArch and its cores, about 110 MiB more, [[step-5.0.1-optional-gaming-apps]]) and the dependencies the ISO lacks there as package files, an offline pacman repository (`bundled.db`), not installed: `owneet-apps` installs them when the user picks an app, with no internet ([[step-5.0.0-optional-web-apps]]). Unsigned in development builds; signed with the release subkey before users get them ([[package-signing]]). |
| `copytoram=n` | The live system reads from the USB stick on demand. By default archiso copies the whole image (~1.6 GB) to RAM first on PCs with plenty of RAM, which made the boot very slow from ordinary USB sticks. The stick must stay plugged in (it must for installing anyway). |
| Silent boot: `quiet splash loglevel=3 rd.udev.log_level=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0` | Only the OwneetOS splash is shown between firmware and console session; no text, no cursor. |
| `plymouth.ignore-serial-consoles` | Without it Plymouth falls back to its text splash because of the serial console below. |
| Boot menu hidden (`timeout 0`) | Tapping Space repeatedly right after choosing the USB stick shows the systemd-boot menu. The menu editor (`e`) always uses the **US keyboard layout** (firmware limitation). |
| **Two ISOs**: the user ISO (default) and the test ISO (`--test`) | The user ISO has only the "OwneetOS" boot entry. The test ISO adds `testers/` ([[step-7.4a-user-iso-and-test-iso]], owner 2026-12-01): the boot entries below ("diagnostics", "test games", "Install OwneetOS (testers)") and the package `owneet-tester` (the report, the test log on an OWNEETLOG stick or on the live stick itself, the testers' installer). Releases build the user ISO only; the test ISO is for the test PCs and the owner's hardware tests, never published. |
| Boot entry **"OwneetOS (diagnostics)"** (test ISO) | Starts the cage session and writes a report (GPUs, NVIDIA choice, drivers, Vulkan, session, RAM, failed units, errors) on **tty9**: press Ctrl+Alt+F9, take a photo, Ctrl+Alt+F1 to go back. Leaves a root shell on tty9: acceptable on the live medium (physical access only); not for installed systems as is. |
| Boot entry **"OwneetOS (test games)"** (test ISO) | The normal session with two test games (mpv test patterns, `owneet.debug.test_games=on`), to test launching, Guide and Resume on a live system, which keeps nothing between boots. For testers. |
| Boot entry **"OwneetOS (system in RAM)"** (test ISO) | The normal session with `copytoram=y`: the whole system image is copied into RAM at start-up (about 2 GB more RAM, a slower start), so a USB stick that drops off during the session no longer stops the system (NiPoGi, 2026-12-06, [[live-stick-lost-during-a-session]]). Its RAM readings are not comparable with the others'. For testers. |
| Initramfs hooks `base udev microcode plymouth modconf archiso block filesystems` | CPU microcode early; the splash runs on the firmware framebuffer. No `kms` hook: it would load nouveau before `owneet-gpu-select` can choose the NVIDIA driver. |
| `console=ttyS0,115200 console=tty0` | Kernel and login prompt also on the serial port, so the test VM can check the boot automatically. The screen stays the main console. |
| root locked | No password login for root. The system runs as the console user `owneet` (autologin on tty1, from `owneet-session`). |
| `vulkan-swrast` (software Vulkan) | Lets `vulkaninfo` and tests run anywhere. It never selects gamescope: only a hardware Vulkan device does. |

## Layout

| Path | Content |
|------|---------|
| `profiledef.sh` | ISO name, label, boot modes, image compression |
| `packages.x86_64` | packages installed in the live system |
| `pacman.conf` | repositories used for the build (pinned snapshot) |
| `efiboot/` | systemd-boot menu and boot entry |
| `testers/` | the test ISO's additions: its boot entries (`efiboot/`) and packages (`packages.x86_64`) |
| `airootfs/` | files copied into the live system |
