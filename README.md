<p align="center"><img src="thanatos/banner.png" alt="Thanatos kernel for Galaxy A55 5G" width="100%"></p>

<!-- Version badges: edit the numbers here on each update. -->
<p align="center">
  <a href="https://github.com/simplehima/thanatos-kernel/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/simplehima/thanatos-kernel?style=for-the-badge&label=Release&labelColor=0b0d12&color=9b6bff"></a>
  <img alt="Linux 6.1.177" src="https://img.shields.io/badge/Linux-6.1.177-9b6bff?style=for-the-badge&labelColor=0b0d12">
  <img alt="KernelSU 3.3.1" src="https://img.shields.io/badge/KernelSU-3.3.1-9b6bff?style=for-the-badge&labelColor=0b0d12">
  <img alt="KernelSU Next 3.4.2" src="https://img.shields.io/badge/KernelSU_Next-3.4.2-9b6bff?style=for-the-badge&labelColor=0b0d12">
  <img alt="SukiSU Ultra 3.0.0" src="https://img.shields.io/badge/SukiSU_Ultra-3.0.0-9b6bff?style=for-the-badge&labelColor=0b0d12">
  <img alt="SUSFS 2.3.0" src="https://img.shields.io/badge/SUSFS-2.3.0-9b6bff?style=for-the-badge&labelColor=0b0d12">
  <img alt="Downloads" src="https://img.shields.io/github/downloads/simplehima/thanatos-kernel/total?style=for-the-badge&label=Downloads&labelColor=0b0d12&color=9b6bff">
</p>

# Thanatos kernel

Custom kernel for the **Samsung Galaxy A55 5G (SM-A556E / SM-A556B, `a55x`, Exynos 1480)**, made for the DeathUI port ROM and H-Death Recovery.

Made by **Hima** ([@Hima_Simple](https://t.me/Hima_Simple)). Support group: https://t.me/GalaxyA55Global

## What it is

- Linux **6.1.177**, from the [exynos1480/android_kernel_samsung_a55x](https://github.com/exynos1480/android_kernel_samsung_a55x) tree (`lineage-24.0`, commit `a12a5903e563`). The kernel that DeathUI ships comes from the same tree.
- Built with AOSP clang 20 (`clang-r547379`), ThinLTO.
- Your choice of root, built in: **KernelSU v3.3.1**, **KernelSU Next v3.4.2** or **SukiSU Ultra v3.0.0**, or no root. SUSFS v2.3.0 (root hiding) runs as a loadable module that the KernelSU Next and SukiSU managers ship and load. Turn on loading at boot with `ksud susfs autoload enable`.
- Each variant comes with SELinux enforcing (normal) or permissive.
- TCP **BBR** by default (cubic and westwood available). MGLRU is on, as in the base tree.
- Fixes an f2fs deadlock that is in the base tree: a bad merge in `f2fs_expand_inode_data()` released `cp_rwsem` twice for pinned files. Samsung RAM Plus (zram writeback to a pinned file on `/data`) hits that path, and the phone froze with a black screen a few minutes after boot.
- Kernel release string `6.1.177-Thanatos`.
- Vendor modules stay stock. The kernel keeps the GKI module interface (KMI), so all vendor modules load, including the TEEGRIS `tzdev` driver, Wi-Fi, camera and GPU. Every build is checked symbol by symbol against the CRCs that the phone's modules expect.

## Variants

| Zip | Root | Manager |
|---|---|---|
| `Thanatos-...-KSU-...zip` | KernelSU (tiann) v3.3.1 | KernelSU manager v3.3.1 or newer |
| `Thanatos-...-KSUN-...zip` | KernelSU Next v3.4.2 | KernelSU Next manager v3.4.2 or newer |
| `Thanatos-...-SukiSU-...zip` | SukiSU Ultra v3.0.0 | SukiSU Ultra manager v3.0.0 or newer |
| `Thanatos-...-Vanilla-...zip` | No root | none |

Every zip also has a `-Permissive` version. It keeps SELinux permissive at all times (`CONFIG_SECURITY_SELINUX_ALWAYS_PERMISSIVE`): nothing can set it to enforcing. Use it only when you need it, for example to debug denials or for a mod that does not work under enforcing. Permissive turns off a main Android security layer, and some banking or integrity checks notice it. Pick the normal zip if you are not sure.

Only one root solution can be active. When you switch between KernelSU, KernelSU Next and SukiSU, install the matching manager and remove the other one. Modules usually carry over, but test before you rely on it.

Root hiding beyond SUSFS is done in userspace and works the same on this kernel: Zygisk Next or ReZygisk, Shamiko, TrickyStore, Play Integrity Fix, HideMyApplist.

## Install

1. Back up your current `boot` partition. H-Death Recovery: Backup, then tick Boot.
2. Flash the Thanatos zip in H-Death Recovery or TWRP (Install zip). AnyKernel3 replaces only the kernel inside `boot`. `init_boot`, `vendor_boot`, `dtbo` and the vendor modules are not touched.
3. Reboot.

On this phone the recovery boots the kernel from `boot` as well, so a broken kernel also stops the recovery from starting. To go back, flash your boot backup. If nothing boots, use Odin in download mode (Volume Up + Volume Down while plugging in USB) and flash a tar that holds your stock `boot.img` in the AP slot.

## Build

```bash
git clone --recurse-submodules https://github.com/simplehima/thanatos-kernel.git
cd thanatos-kernel
CLANG_DIR=/path/to/clang-r547379 ./build_thanatos.sh ksun      # vanilla | ksu | ksun | sukisu, add -perm for permissive
```

Then check vendor module compatibility and pack the flashable zip:

```bash
thanatos/tools/crcgate.sh out/ksun <folders with the phone's .ko files>   # crc_mismatch must be 0
thanatos/tools/pack_ak3.sh ksun v1.2                                       # zip lands in out/
```

Full guides for users and developers are in the [wiki](https://github.com/simplehima/thanatos-kernel/wiki).

Before building, the GKI protected-exports list is deleted (`android/abi_gki_protected_exports_*`, already done in this tree). Otherwise vendor modules that are signed with another key lose access to protected symbols.

## Disclaimer

Flashing kernels can brick your phone, trip Knox and void the warranty. You flash at your own risk. The authors are not responsible for any damage or data loss.

## Credits

- Linux kernel and Samsung's open source release (GPL-2.0)
- LineageOS and the exynos1480 team for the a55x tree
- KernelSU (tiann), KernelSU Next, SukiSU Ultra, SUSFS (simonpunk), AnyKernel3 (osm0sis)

## License

GPL-2.0, as the Linux kernel. See `COPYING`.
