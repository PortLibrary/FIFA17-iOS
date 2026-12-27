# FIFA 17 for iOS

The Xbox 360 version of FIFA 17, recompiled to native ARM64 and drawn with Metal on iPhone and iPad. By [PortLibrary.com](https://portlibrary.com).

<img src="docs/launcher.png" width="640" alt="The FIFA 17 launcher with Play, Load ISO and Settings">

- **No JIT.** The game code is translated ahead of time, so nothing has to be enabled before you play.
- **iOS 26.0 or later.**
- **Launcher** with Play, Load ISO and Settings. It checks your disc image before the game starts.
- **Graphics settings:** render resolution, output resolution, MetalFX upscaling, texture filtering.
- **Controls:** touch controls you can move and resize, or a game controller with vibration and dead zones.

> This repository has no game, no game code and no IPA. You build the app on a Mac from your own Xbox 360 disc.

## Status

| Device | Result |
|---|---|
| iPhone 17 Pro | Playable, runs smoothly at 60 FPS |
| Mac with Apple silicon, through PlayCover | Kick Off matches run at about 60 FPS |

Other devices have not been tested. Menus, the practice arena and Kick Off work. Career Mode is not confirmed yet. The first visit to a stadium or menu can pause for up to a second while its shaders compile. Online modes need EA's servers and do not work. The app uses about 1.1 GB of memory on the Mac, so devices with less memory may struggle. Reports are welcome in Issues.

## Supported disc

One revision is supported, and both the build and the app check for it: the Xbox 360 disc with English, French and Dutch. The PS3, PS4, Xbox One and PC versions do not work.

| | |
|---|---|
| Title ID | `454109F4` |
| Media ID | `039335EA` |
| SHA-256 of `default.xex` | `7e83db6e1d78f2abcb94d87503fd707e76a3b759c309327d2a71faaa8d0ff98c` |

## Build

You need a Mac with Apple silicon, Xcode with the iOS 26 SDK or later, CMake, Ninja, Python 3 and your own disc image.

### 1. Create the project

```sh
git clone https://github.com/PortLibrary/FIFA17-iOS.git
cd FIFA17-iOS
scripts/setup.sh
cd project
```

This port is a set of changes to [ibuhs/WWE2K17iOS](https://github.com/ibuhs/WWE2K17iOS) and [ibuhs/Fifa19iOS](https://github.com/ibuhs/Fifa19iOS). The script downloads both at fixed commits and adds the changes. The remaining steps run inside `project/`.

### 2. Translate the game code

Extract the macOS build of the [ReXGlue SDK 0.13.1](https://github.com/rexglue/rexglue-sdk/releases/tag/v0.13.1) to `local/rexglue-sdk`.

```sh
python3 stage.py '/path/to/FIFA 17.iso'
(cd local && rexglue-sdk/bin/rexglue codegen fifa17_manifest.toml)
```

This translates the game and its three extra libraries.

### 3. Build the runtime and the Metal driver

Follow steps 2 and 3 of the [WWE2K17iOS build guide](https://github.com/ibuhs/WWE2K17iOS/blob/7371c899cb2d870a95f55f0c4ee85a971c82e60a/README.md#build). They are the same for this game. Build XeniOS from commit `0761cac73829cbb7dc2b85ba4060fe01e6d4bb27`, and run `python3 xenia-build.py slang` in it before CMake if it reports that `slangc` is missing.

### 4. Build the app

```sh
cmake -S ios-app -B local/build-ios -G Ninja \
  -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphoneos \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=26.0 \
  -DCMAKE_BUILD_TYPE=Release -DREXGLUE_RECOMP_OPTIMIZATION=O1 \
  -DREXGLUE_SDK="$PWD/local/rexglue-sdk" \
  -DREXGLUE_IOS_SOURCE="$PWD/local/rexglue-source" \
  -DFIFA17_METAL_DRIVER="$PWD/local/xenios-gpu/ios/librexgpu-xenos-metal.dylib"
cmake --build local/build-ios
../scripts/package.sh
```

The IPA lands in `local/ipa/`. Install it with your usual sideloading tool. It contains compiled game code, so keep it for yourself.

## Play

1. Open the app and tap **Load ISO**. Choose your disc image in Files. The app checks it and copies it, which takes about 9 GB of space.
2. Tap **Play**.

You can also copy the disc image into the app's folder with Finder or the Files app.

## Credits

- [ibuhs/WWE2K17iOS](https://github.com/ibuhs/WWE2K17iOS) and [ibuhs/Fifa19iOS](https://github.com/ibuhs/Fifa19iOS): the iOS recipe this port builds on
- [ReXGlue](https://github.com/rexglue/rexglue-sdk): static recompiler and runtime
- [XeniOS](https://github.com/xenios-jp/XeniOS) and [Xenia](https://github.com/xenia-project/xenia): the renderer

## License

Our own files are under the [BSD 3-Clause License](LICENSE). WWE2K17iOS and Fifa19iOS are not part of this repository and stay under their author's terms. Notices for the other projects are in [third-party/](third-party).

Not affiliated with or endorsed by EA SPORTS, Electronic Arts, FIFA or Microsoft. All names belong to their owners.
