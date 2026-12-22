# lera-archive

An Android app to manage a library of physical books.

> Project description: coming soon.

Stack: **Kotlin + Jetpack Compose**, built with Gradle. The development
environment comes from a Nix flake.

## Requirements

- Linux x86_64. The flake supports only this system, because the Android
  emulator in nixpkgs runs only there (and on macOS).
- [Nix](https://nixos.org/download) with flakes enabled
  (`experimental-features = nix-command flakes`).
- For the emulator: KVM. Check that `/dev/kvm` exists and that your user can
  read and write it.

## Dev shell

```sh
nix develop          # main shell: Android SDK, JDK, Gradle, editor tools
nix develop .#studio # the same, plus Android Studio wired to the Nix SDK
```

The first start downloads and unpacks the Android SDK (a few GB). The NixOS
binary cache does not store unfree packages, so Nix unpacks Google's SDK zips
locally. Later starts are instant.

The shell sets:

| Variable | Value |
|---|---|
| `ANDROID_HOME` | the Nix-built SDK (`/nix/store/…-androidsdk/libexec/android-sdk`) |
| `JAVA_HOME` | JDK 21 |
| `GRADLE_OPTS` | points Gradle at the SDK's `aapt2` (see [NixOS notes](#nixos-notes)) |
| `ARCHIVE_EMULATOR_IMAGE` | the system image used by `just avd` |

## Versions

Pinned in `flake.lock`: nixpkgs `nixos-26.11`, revision `1fbe61b` (2026-12-20).

| Tool | Version |
|---|---|
| JDK | 21.0.13 |
| Gradle (for creating a project; builds use `./gradlew`) | 9.9.4 |
| Android SDK platforms | 36, 37.2 |
| Android SDK build-tools | 36.0.0, 37.0.0 |
| platform-tools (`adb`) | 37.0.1 |
| cmdline-tools (`sdkmanager`, `avdmanager`) | 23.0 |
| emulator | 37.3.9 |
| System image | `android-36;google_apis;x86_64` |
| Android Studio (`.#studio` only) | 2026.2.2.9 |
| kotlin-language-server | 1.3.13 |
| ktfmt | 0.63 |
| taplo (TOML) | 0.10.0 |
| lemminx (XML) | 0.31.2 |
| sqlite3, jq, git, just | from nixpkgs |

Known to work together for the app: Android Gradle plugin **9.5.3**, Kotlin
Compose compiler plugin **2.5.0**, Compose BOM **2026.12.00**, and
`compileSdk { version = release(37) { minorApiLevel = 2 } }`.

Check what the SDK really contains:

```sh
sdkmanager --list_installed
```

Update all tools: `nix flake update`, then commit the new `flake.lock`. After an
update, re-check the versions above.

## Emulator

The recipes are in `justfile` (`just --list` shows them):

```sh
just avd       # create the "archive" device once (saved in ~/.android/avd/)
just emulator  # start it
just emulator -no-window -no-audio   # headless, e.g. for tests
```

Useful `adb` commands:

```sh
adb devices                                   # connected phones and emulators
adb shell getprop sys.boot_completed          # prints 1 when boot is done
adb install path/to/app-debug.apk             # install an APK
adb shell am start -n <package>/.MainActivity # start the app
adb logcat                                    # device log
adb emu kill                                  # stop the emulator
```

A real phone works too: enable *Developer options → USB debugging*, connect it,
and check `adb devices`.

## Building and testing

Run these once the Android project exists (from inside `nix develop`):

```sh
./gradlew assembleDebug        # build app/build/outputs/apk/debug/app-debug.apk
./gradlew installDebug         # build and install on the running emulator/phone
./gradlew testDebugUnitTest    # unit tests on the JVM (no device needed)
./gradlew connectedCheck       # instrumented tests on the emulator/phone
```

## Editor

### Helix

Start `hx` from inside `nix develop`, so it finds the language servers.
`.helix/languages.toml` adds the project config:

- Kotlin and `*.gradle.kts`: `kotlin-language-server`. Format with `:format`
  (uses `ktfmt --kotlinlang-style`).
- TOML (`gradle/libs.versions.toml`): `taplo`.
- XML (`AndroidManifest.xml`, `res/**/*.xml`): `lemminx`.

Check with `hx --health kotlin` (also `toml`, `xml`).

`kotlin-language-server` is the only Kotlin server in nixpkgs, and it has
limited support for Android projects: completion for Android and Compose APIs
may be poor. Use Android Studio when you need Compose previews, the layout
inspector, or better completion.

### Android Studio

`nix develop .#studio`, then run `android-studio`. It already uses the Nix SDK.
Do not let it install or update SDK parts: the Nix SDK is read-only (see below).

## NixOS notes

- **The SDK is read-only.** Gradle cannot download missing SDK parts. If a build
  fails with `The SDK directory is not writable`, the error names the missing
  part (for example `build-tools;36.0.0`). Add it to
  `composeAndroidPackages` in `flake.nix` and re-enter the shell.
- **Android 37 has minor API levels.** In `flake.nix`, `"37"` means 37.0. Use
  `"37.2"` (or newer) to match `compileSdk`.
- **aapt2.** The Android Gradle plugin downloads its own `aapt2` binary, which
  does not run on NixOS. `GRADLE_OPTS` points it to the SDK's copy instead.
  Because of this, every build prints the warning
  `The option setting 'android.aapt2FromMavenOverride=…' is experimental`.
  This is expected.
- **`Unable to strip the following libraries`** is harmless: stripping needs
  the NDK, which the flake leaves out. The libraries are packaged unstripped.
- **License.** `flake.nix` sets `android_sdk.accept_license = true`, which
  accepts the Android SDK License. By using this flake, you accept it.
