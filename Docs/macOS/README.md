# Jazz² Resurrection for macOS

An unofficial, open-source reimplementation of *Jazz Jackrabbit 2* (1998) for Mac. It is not affiliated with or
endorsed by the owners of *Jazz Jackrabbit*. The original game files are **not** included: you need your own copy of
*Jazz Jackrabbit 2* (the original release, *The Secret Files*, *Holiday Hare '98* or *Christmas Chronicles*), for
example from GOG or the original CD.

## Requirements

- macOS 12.6 Monterey or newer
- Apple Silicon or Intel Mac (one universal app runs on both)
- Free disk space for a copy of the game files and the converted cache

## Installing

1. Open the `.dmg` and drag the app onto the **Applications** folder.
2. Start the app from **Applications** or Launchpad.
3. The first time, the main menu shows **Import Game Files**. Choose it and select the folder where *Jazz Jackrabbit 2*
   is installed, the one that contains `Anims.j2a`. A mounted game disc or the GOG installation folder works too.
4. The game copies the files, restarts itself, and converts them while the intro plays. This happens only once.

### Copying the files by hand instead

Copy the contents of the original game folder into:

```
~/Library/Application Support/Jazz² Resurrection/Source/
```

In Finder, choose **Go → Go to Folder…** (Shift-Command-G) and paste the path above. The **Library** folder is
hidden by default, so this is the easiest way to get there.

## Where the game keeps its files

| What | Location |
| --- | --- |
| Original game files you imported | `~/Library/Application Support/Jazz² Resurrection/Source/` |
| Converted cache (safe to delete) | `~/Library/Application Support/Jazz² Resurrection/Cache/` |
| Settings and progress | `~/Library/Application Support/Jazz² Resurrection/Jazz2.config` |
| Log (when enabled in Options → Gameplay) | `~/Library/Application Support/Jazz² Resurrection/Jazz2.log` |

## Settings

All settings are in the game's own **Options** menu: graphics (fullscreen, resolution, scaling filters including
pixel-perfect and CRT, V-Sync, frame limit), sounds, controls (keyboard and gamepad remapping) and gameplay.

On the first start the game asks for a gameplay preset. Choose **Legacy** for the original 1998 movement and
behaviour. Scaling filters and other enhancements are optional and can be switched off at any time.

## Controllers

Controllers are supported through SDL's controller database, which covers Xbox, PlayStation, Nintendo Switch Pro and
most USB and Bluetooth gamepads. The models tested on macOS are listed in the release notes. Pair a Bluetooth
controller in **System Settings → Bluetooth** first, then start the game. Buttons can be remapped in
**Options → Controls**. Extra controller mappings can be added in a `gamecontrollerdb.txt` file next to
`Jazz2.config`.

## Multiplayer

- **Local**: 2 to 4 players on one Mac, each with a controller or a part of the keyboard.
- **Online and LAN**: **Play Multiplayer → Join Server** lists games on your network and public servers. macOS asks
  for permission to find devices on your local network the first time; allow it to see LAN games. Hosting a game
  asks to accept incoming connections; allow it, and forward UDP port 7438 on your router for internet players.

## Troubleshooting

**"Jazz² Resurrection" can't be opened because Apple cannot check it for malicious software.**
The build you have isn't notarized. Right-click (or Control-click) the app in Applications, choose **Open**, then
**Open** again. Builds made with `Utilities/macOS/build-universal.sh` and a Developer ID are notarized and don't show
this.

**The app says it is damaged and can't be opened.**
The download was quarantined without a valid signature. Delete the app and install it again from the DMG. If you
built it yourself and trust it, run `xattr -dr com.apple.quarantine "/Applications/Jazz² Resurrection.app"`.

**Import says "No game files found".**
Select the folder that directly contains `Anims.j2a` (or `AnimsSw.j2a` for the shareware demo), or its parent folder.
Installers that are still packed (`.exe` setup files) have to be installed or extracted first, for example with
the GOG installer on a Windows PC or with a tool such as `innoextract`.

**The intro has no sound the first time.**
Expected: the sound effects are converted while the intro plays. They are there from the second start on.

**No sound, or sound stops after switching to headphones.**
The game follows the macOS default output device. Choose the device in **System Settings → Sound → Output**. If sound
is still missing, quit and restart the game, and enable logging in **Options → Gameplay** to see the audio messages.

**A controller isn't detected.**
Check that it appears in **System Settings → Game Controllers** (macOS 13+). Reconnect it while the game is running;
controllers can be added and removed at any time. If macOS asks for **Input Monitoring** permission, allow it.

**LAN games don't appear.**
Allow the game in **System Settings → Privacy & Security → Local Network**. You can always join by typing the host's
address in **Join Server**.

**The game is too small or blurry on a Retina display.**
Use **Options → Graphics → Rescale Mode**. *None* is pixel-perfect, the others are optional filters.

**Something else is wrong.**
Enable **Options → Gameplay → Logging to File**, reproduce the problem, and attach `Jazz2.log` from the folder above
to a bug report.

## Building from source

Requirements: Xcode Command Line Tools (`xcode-select --install`) and CMake 3.15 or newer (`brew install cmake`).
Build dependencies are downloaded automatically.

```bash
# One architecture, for development
cmake -B build -D CMAKE_BUILD_TYPE=Release -D NCINE_PREFERRED_BACKEND=SDL2 -D NCINE_PREFERRED_RHI=Metal
cmake --build build --parallel
cd build && cpack -G Bundle          # makes the .app inside a .dmg

# Xcode project, for debugging
cmake -B build-xcode -G Xcode -D NCINE_PREFERRED_BACKEND=SDL2 -D NCINE_PREFERRED_RHI=Metal
open build-xcode/Jazz2.xcodeproj

# Universal release DMG
Utilities/macOS/build-universal.sh
```

To run a development build without packaging, put the original game files in `Source/` and start the executable
from the repository root, or import them from the main menu.

### Signing and notarization

Requires a paid Apple Developer account and a **Developer ID Application** certificate in the keychain.

```bash
# Once: store notarization credentials in the keychain (prompts for an app-specific password)
xcrun notarytool store-credentials jazz2-notary --apple-id you@example.com --team-id TEAMID

# Every release
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" NOTARY_PROFILE=jazz2-notary \
	Utilities/macOS/build-universal.sh
```

## License

The game is free software under the GNU General Public License v3, see `LICENSE.txt` in the app bundle
(`Contents/Resources`). Third-party components and their licenses are listed in `ThirdPartyNotices.txt` next to it,
and the license files of the bundled libraries, from the versions that were built, are in the `Licenses` folder.
After changing dependencies, regenerate the notices with `Utilities/macOS/generate-third-party-notices.py`.
The source code of every release has to be published together with it.
