# TapyBot Bridge: releases

This repository publishes **only the installers of the TapyBot bridge**, the program that runs on
the workshop computer and talks to the machines (3D printers, lasers and others).

**There is no app source code here.** Only releases, the public key and the workflow that signs
each version. Issues, Discussions, Wiki, Projects and PRs are turned off.

Portugues: [README.md](README.md)

## Where to download

- The easiest way is the download page on `tapybot.app`: it detects your system and shows the
  right button.
- Or take the file straight from the **Releases** tab. The newest stable version is the one
  marked **Latest**.

Files of each version (`<v>` is the version number):

| System | File |
|---|---|
| Windows | `tapybot-ponte_<v>_windows_x64-setup.exe` (regular installer) and `tapybot-ponte_<v>_windows_x64.msi` (for company IT) |
| macOS | `tapybot-ponte_<v>_macos_universal.dmg` (only in versions built with the Mac turned on, see below) |
| Linux | `tapybot-ponte_<v>_linux_x64.deb` and `tapybot-ponte_<v>_linux_x64.AppImage` |
| Raspberry Pi (64-bit) | `tapybot-ponte_<v>_linux_arm64_headless.tar.gz` (installed by the command on the website) |

The bridge updates itself: it reads `latest.json` and checks the signature before installing.

## Checking the signature by hand (optional)

Everything that matters is signed with the TapyBot updater key. The **public** key is in
[`PUBKEY.txt`](PUBKEY.txt).

1. Check the hash list: download `SHA256SUMS` and `SHA256SUMS.sig` and verify the signature with
   [minisign](https://jedisct1.github.io/minisign/) (`PUBKEY.txt` is already in minisign format; only the `.sig` is base64):

   ```sh
   base64 -d SHA256SUMS.sig > SHA256SUMS.minisig
   minisign -V -p PUBKEY.txt -m SHA256SUMS -x SHA256SUMS.minisig
   ```

2. Check the file you downloaded against the list (run it in the folder with the files):

   ```sh
   sha256sum -c --ignore-missing SHA256SUMS
   ```

   On macOS: `shasum -a 256 -c SHA256SUMS` (it complains about files you did not download, that is normal).

If a check fails, **do not install** and report it through [`SECURITY.md`](SECURITY.md).

## License

Use allowed together with TapyBot, no source code. See [`LICENSE-USO.md`](LICENSE-USO.md).

## Maintenance note: the Mac

The Mac build is **ready but turned off** until the Apple credentials exist. Until then, releases
only have Windows and Linux: `latest.json` has no `darwin-aarch64` or `darwin-x86_64`,
`downloads.json` has no `macos-universal`, and `SHA256SUMS` lists nothing from the Mac. To turn it on:

1. create the 6 secrets `APPLE_CERTIFICATE`, `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`,
   `APPLE_API_ISSUER`, `APPLE_API_KEY` and `APPLE_API_PRIVATE_KEY` in the `ponte-build` environment of
   the private build repository;
2. set the variable `PONTE_MAC_ENABLED=true` in that repository;
3. the first release with the Mac will list `darwin-aarch64` and `darwin-x86_64` in `latest.json`.
