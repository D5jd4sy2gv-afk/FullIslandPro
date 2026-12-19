# Full Island Pro

Full Island Pro is an iOS research prototype for device detection, layout-profile selection, and safe validation workflows for older iPhone models.

## Current status

- SwiftUI app shell and Chinese UI
- Device model, iOS version, current native resolution, and hardware Dynamic Island identification
- App-sandbox read/write self-check
- Six layout profile choices
- Profile confirmation sheet
- Explicit refusal to claim system-level write access without a verified adapter

**Important:** this repository does not currently contain a SpringBoard injection mechanism, a supported system-wide Dynamic Island override, or a system display plist writer. Certificate signing and LiveContainer do not by themselves grant access to protected system locations. The app therefore does not modify `/Library/Preferences` and does not claim that a layout has been applied.

## Build

Install XcodeGen, then:

```sh
cd FullIslandPro
xcodegen generate
xcodebuild -project FullIslandPro.xcodeproj -scheme FullIslandPro -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

## Layout profiles

The UI includes Keep Current Layout, iPhone 14 Pro, iPhone 14 Pro Max, iPhone 16 Pro, iPhone 16 Pro Max, and iPhone Air. Candidate resolution values must be verified against the exact device and iOS build before any future implementation uses them.

## Safety

Any future system adapter must:
1. verify the exact iOS build and device identifier;
2. use an authorized and ABI-verified mechanism;
3. back up the exact original state and verify the backup;
4. validate the resulting layout;
5. provide a tested restoration path;
6. stop without writing when any precondition fails.

No warranty is made that older hardware can reproduce native Dynamic Island behavior.


## Current device display information

The home screen displays the device's native screen pixel dimensions and identifies whether the hardware family has Apple's native Dynamic Island. This is a hardware-family indicator only; it cannot prove that a third-party forced layout is currently active.
