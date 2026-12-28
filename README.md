# OrangeFox for raspite (Amazon Fire HD 8 / HD 8 Plus, 12th Gen)

Builds OrangeFox (`fox_12.1`) from Rortiz2's raspite TWRP tree.

**Status: not compiled or booted yet.** The config, workflow and image checker
have been tested, but no one has run the result on a tablet.

| File | Purpose |
|---|---|
| `vendorsetup.sh` | The port itself: OrangeFox settings for raspite |
| `build.sh` | Syncs the sources, adds the device tree, builds, checks |
| `check_image.py` | Refuses images that are the wrong size, format or missing key files |
| `.github/workflows/build.yml` | Runs `build.sh` on GitHub |

## Build on GitHub

1. Create an empty **public** repository (free runners, more resources).
2. From this folder:

       git init -b main
       git add -A
       git commit -m "OrangeFox for raspite"
       git remote add origin https://github.com/YOUR_NAME/YOUR_REPO.git
       git push -u origin main

3. Open **Actions > Build OrangeFox for raspite > Run workflow**.
4. Download the `OrangeFox-raspite` artifact when it finishes.

If the build says the image is too big, run it again with size set to `drastic`.

## Build on Linux

Needs x86_64 Linux, 16 GB RAM, 80 GB free disk and the packages listed in the workflow.

    ./build.sh ~/fox_raspite

## Install

You need an unlocked bootloader and working TWRP from Rortiz2's XDA thread.

1. Boot TWRP and back up the current recovery. The file must be exactly 50331648 bytes.

       adb pull /dev/block/by-name/recovery twrp-backup.img

   Also keep the unlock ZIP on your computer.

2. Flash only the recovery partition:

       adb reboot bootloader
       fastboot flash recovery OrangeFox-raspite-recovery.img
       fastboot reboot recovery

3. To go back:

       fastboot flash recovery twrp-backup.img

Use the `.img` first. Once it boots, the OrangeFox ZIP adds the extra addons.

## Test before relying on it

- [ ] Screen, touch and brightness
- [ ] `adb shell` and MTP
- [ ] `/data` decrypts, with and without a PIN
- [ ] MicroSD and USB OTG
- [ ] `adb shell ls -l /dev/block/by-name/` shows `lk`, `tee1` and `tee2` pointing to `/dev/null`
- [ ] Backup, then restore, of `boot` only
- [ ] Sideload a ZIP

If something fails, save the log: `adb pull /tmp/recovery.log`

## Do not

- Set `OF_USE_LZMA_COMPRESSION=1`. This kernel only reads gzip and LZ4 ramdisks.
- Remove `fix-symlinks.sh`. It stops ROM ZIPs overwriting the unlocked bootloader.
- Flash or restore **Bootloader**, **TEE1** or **TEE2** from the recovery menus.
  Those entries reach the real partitions, and a bad write can brick the tablet.

## Credits

Device tree: R0rt1z2 (Apache-2.0). Recovery: OrangeFox and TeamWin (GPL-3.0).
