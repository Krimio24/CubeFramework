# Cube Framework 1.0.0

Cross-platform Haxe framework powered by the system WebView (Windows, Linux, macOS, Android, iOS).

Status: this package, as it is now, has not been compiled or tested.

## Setup (once), from this folder

    powershell -ExecutionPolicy Bypass -File setup.ps1
    haxelib dev cube .

`setup.ps1` is only needed for Windows builds.

## The cube command (Windows)

    haxelib run cube setup

Installs `cube.exe` in your Haxe folder (needs hxcpp). Then use `cube build`, `cube run`,
`cube build android`, `cube build ios`, `cube update`, `cube clean`, `cube new <folder>`.

## Windows

Requires Haxe, hxcpp, Visual Studio Build Tools (C++) and the WebView2 Runtime.

    cd example
    haxelib run cube run

Output in `export/windows/`: `App.exe`, `app.pak`, `assets.pak`.
Other commands: `new <folder>`, `build`, `update`, `clean`.

Quick reload: with the app open, run `haxelib run cube update`, then press F5.

The console is hidden. To show it, set `console = true` under `[window]`.

## Android

Requires JDK 17, Android SDK 36 and Android Studio (or Gradle 8.13 on the PATH). No NDK or hxcpp.

    haxelib run cube build android

The project is generated in `export/android`. Debug APK, Android 8.0 or later.

- The back button arrives as `Escape`.
- `System.flash` does nothing.
- The first notification asks for permission and is not shown.
- Live Updates need Android 16 and depend on the system and manufacturer.

## iOS without a Mac

1. Push this folder (including `.github`) to a GitHub repository.
2. On GitHub: Actions > iOS > Run workflow.
3. Download the `CubeApp-ipa` artifact and unzip it.
4. Install `CubeApp.ipa` from Windows with Sideloadly, using your Apple ID and a USB cable.
5. On the iPhone: enable Developer Mode and trust your account.

With a free Apple ID the app expires after 7 days. The workflow builds the `example` project.
`flash` and `close` do nothing on iOS.

Live Activities (iOS 16.2+): `LiveActivity` shows on the Lock Screen and Dynamic Island.
iOS suspends the app in the background, so progress stops there until you return.
In Sideloadly, keep app extensions (do not remove them).
JavaScript errors are shown in a red bar.

## API

`Game`, `Scene`, `Sprite`, `Text`, `WebView`, `Group`, `Camera`, `Tween`, `Ease`, `Timer`, `Collision`,
`Shader`, `Input`, `Haptics`, `Audio`, `Video`, `Paths`, `Assets`, `System`, `LiveActivity`.

    Audio.playMusic(Paths.music("menu"));      // assets/music/menu.ogg
    Audio.play(Paths.sound("click"));          // assets/sounds/click.ogg
    Video.play(Paths.video("intro"), onEnd);   // assets/videos/intro.mp4
    add(new WebView(40, 40, 600, 400, "https://example.com"));

## Haptics

    Haptics.vibrate(intensity, ms);   // intensity 0..1, phone and gamepad

On iOS and Android the duration is capped at 5 seconds.

## UI

`cube.ui.Button`, `Switch`, `Slider`, `TabBar`. HTML recreations of Liquid Glass (iOS),
Material (Android, web) and Fluent (Windows). Positions are screen percentages.

    new cube.ui.Button(5, 50, "Play", () -> trace("play"));
    cube.ui.UI.setTheme("material");   // optional override

## Linux & macOS

- **Linux**: Requires Haxe, `hxcpp`, a C++17 compiler, `pkg-config`, `libgtk-3-dev`, and `libwebkit2gtk-4.1-dev` (or `4.0`). Run `haxelib run cube build` (or `run`).
- **macOS**: Requires Haxe, `hxcpp`, and Xcode Command Line Tools (`Cocoa` and `WebKit`). Run `haxelib run cube build` (or `run`).

## Haptics

    Haptics.vibrate(intensity, ms);   // intensity 0..1, phone and gamepad

On iOS and Android the duration is capped at 5 seconds.

## UI

`cube.ui.Button`, `Switch`, `Slider`, `TabBar`. HTML recreations of Liquid Glass (iOS),
Material (Android, web) and Fluent (Windows). Positions are screen percentages.

    new cube.ui.Button(5, 50, "Play", () -> trace("play"));
    cube.ui.UI.setTheme("material");   // optional override

## Current limits

- `cube.toml` supports a subset of TOML.
- The JS <-> native bridge only covers `System` features.
- Paks do not protect content and are limited to 2 GB.
