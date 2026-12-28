#!/usr/bin/env python3
"""Checks a raspite recovery.img before it goes anywhere near the tablet.

usage: check_image.py recovery.img Image.gz
"""
import gzip
import struct
import sys

PARTITION = 50331648  # 48 MiB, BOARD_RECOVERYIMAGE_PARTITION_SIZE
PAGE = 4096           # fixed for boot header v3
REQUIRED = [
    "system/bin/recovery",
    # Hides lk/tee1/tee2 so ROM zips can't overwrite the unlocked bootloader
    "system/bin/fix-symlinks.sh",
    "init.recovery.mt8169.rc",
    "init.recovery.usb.rc",
    "lib/modules/modules.load.recovery",
    "lib/modules/mediatek-drm.ko",
    # Needed to decrypt /data
    "vendor/bin/tee-supplicant",
    "vendor/bin/hw/android.hardware.keymaster@4.0-service.optee",
    "system/etc/twrp.fstab",
]


def cpio_files(data):
    files, pos = {}, 0
    while data[pos:pos + 6] in (b"070701", b"070702"):
        f = [int(data[pos + 6 + i * 8:pos + 14 + i * 8], 16) for i in range(13)]
        size, namesize = f[6], f[11]
        name = data[pos + 110:pos + 110 + namesize - 1].decode(errors="replace")
        start = (pos + 110 + namesize + 3) & ~3
        if name == "TRAILER!!!":
            return files
        files[name[2:] if name.startswith("./") else name.lstrip("/")] = data[start:start + size]
        pos = (start + size + 3) & ~3
    raise ValueError("ramdisk is not a complete cpio archive")


def main(img_path, kernel_path):
    img = open(img_path, "rb").read()
    want_kernel = open(kernel_path, "rb").read()
    bad = []

    def check(ok, msg):
        print(("  ok    " if ok else "  FAIL  ") + msg)
        if not ok:
            bad.append(msg)
        return ok

    if not check(img[:8] == b"ANDROID!", "is an Android boot image"):
        return 1
    ksize, rsize = struct.unpack_from("<II", img, 8)
    version = struct.unpack_from("<I", img, 40)[0]
    if not check(version == 3, f"boot header version is 3 (found {version})"):
        return 1

    check(len(img) <= PARTITION, f"fits the 48 MiB partition ({len(img)} bytes)")
    kernel = img[PAGE:PAGE + ksize]
    check(kernel == want_kernel, "kernel matches the one in the raspite tree")

    rstart = PAGE + (ksize + PAGE - 1) // PAGE * PAGE
    ramdisk = img[rstart:rstart + rsize]
    used = rstart + rsize
    print(f"        kernel {ksize / 2**20:.1f} MiB, ramdisk {rsize / 2**20:.1f} MiB, "
          f"about {(PARTITION - used) / 2**20:.1f} MiB free")

    if check(ramdisk[:2] == b"\x1f\x8b", "ramdisk is gzip (this kernel can't read LZMA)"):
        try:
            files = cpio_files(gzip.decompress(ramdisk))
        except (ValueError, OSError, EOFError) as e:
            check(False, f"ramdisk unpacks ({e})")
        else:
            for name in REQUIRED:
                check(name in files, f"contains {name}")
            rc = files.get("init.recovery.mt8169.rc", b"")
            check(b"exec_start fix-symlinks" in rc, "bootloader protection runs at boot")
            check(any("orangefox" in n.lower() or n.endswith("etc/fox.cfg") for n in files),
                  "is an OrangeFox ramdisk")

    foot = img[-64:]
    if check(foot[:4] == b"AVBf", "has an AVB footer"):
        vb_off = struct.unpack_from(">Q", foot, 20)[0]
        vb = img[vb_off:vb_off + 256]
        if check(vb[:4] == b"AVB0", "has AVB metadata"):
            rollback = struct.unpack_from(">Q", vb, 112)[0]
            check(rollback == 10, f"AVB rollback index is 10 (found {rollback})")

    print(f"\n{'DO NOT FLASH: ' + str(len(bad)) + ' check(s) failed' if bad else 'All checks passed'}")
    return 1 if bad else 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sys.exit(main(*sys.argv[1:]))
