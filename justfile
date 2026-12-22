# Run inside `nix develop`. List recipes with `just --list`.

avd_name := "archive"

# Create the emulator device once (saved in ~/.android/avd/).
avd:
    avdmanager create avd --force --name {{avd_name}} --package "$ARCHIVE_EMULATOR_IMAGE" --device pixel_8

# Start the emulator (run `just avd` first).
emulator *flags:
    emulator -avd {{avd_name}} -no-boot-anim {{flags}}
