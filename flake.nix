{
  description = "Archive: Android app (Kotlin + Jetpack Compose) to manage a library of physical books";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      # The Android emulator in nixpkgs supports x86_64 Linux (and macOS) only.
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true; # Android SDK and Android Studio are unfree.
          # Accepts the Android SDK License on your behalf. Without it, the SDK
          # refuses to build and prints the license text.
          android_sdk.accept_license = true;
        };
      };

      jdk = pkgs.jdk21;

      buildToolsVersion = "37.0.0";
      emulatorPlatform = "36"; # nixpkgs has no system images for 37 yet.

      android = pkgs.androidenv.composeAndroidPackages {
        # Android 37 has minor API levels; "37" alone means 37.0. Current Compose
        # libraries need compileSdk 37.1 or later.
        platformVersions = [ "36" "37.2" ];
        # 36.0.0 is the default of the Android Gradle plugin 9.5. Gradle cannot
        # install missing parts into the read-only Nix SDK, so list them here.
        buildToolsVersions = [ "36.0.0" buildToolsVersion ];
        includeEmulator = true;
        includeSystemImages = true;
        # One image only. The defaults pull 4 CPU types x 4 image types (many GB).
        systemImageTypes = [ "google_apis" ];
        abiVersions = [ "x86_64" ];
        includeCmake = false;
        includeNDK = false;
      };

      androidSdk = android.androidsdk;
      sdkRoot = "${androidSdk}/libexec/android-sdk";

      mkShell = name: extra: pkgs.mkShell {
        packages = [
          androidSdk # sdkmanager, avdmanager, adb, emulator
          jdk
          pkgs.gradle_9 # only to create a project; builds then use ./gradlew

          # Editor support (Helix): Kotlin, TOML (version catalog), XML (manifest, res/)
          pkgs.kotlin-language-server
          pkgs.ktfmt
          pkgs.taplo
          pkgs.lemminx

          pkgs.sqlite # inspect the app's database after `adb pull`
          pkgs.jq
          pkgs.git
          pkgs.just
        ] ++ extra;

        ANDROID_HOME = sdkRoot;
        JAVA_HOME = jdk.home;
        ARCHIVE_EMULATOR_IMAGE = "system-images;android-${emulatorPlatform};google_apis;x86_64";
        # The Android Gradle plugin downloads its own aapt2 from Maven. That binary
        # is linked for a normal Linux and does not run on NixOS; use the SDK's copy.
        GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${sdkRoot}/build-tools/${buildToolsVersion}/aapt2";

        shellHook = ''echo "archive dev shell: ${name} (ANDROID_HOME=$ANDROID_HOME)"'';
      };
    in
    {
      devShells.${system} = {
        default = mkShell "android" [ ];
        # Same shell plus Android Studio, wired to the Nix SDK. Large download;
        # useful for Compose previews and the layout inspector.
        studio = mkShell "android + studio" [ (pkgs.android-studio.withSdk androidSdk) ];
      };
    };
}
