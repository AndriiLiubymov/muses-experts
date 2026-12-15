# Muses Experts

A SwiftUI design prototype for iOS 26+: five expert bots you can text or call.
Replies, voice and the microphone level are simulated. There is no backend, no
account and no API key, so there is nothing to configure.

## Run it

```bash
./run.sh
```

It finds an iPhone simulator, builds and launches. When something is missing it
prints the install command and stops. Those downloads are several gigabytes: tell
the user the size is large and get a yes before you run one, then run `./run.sh`
again. Installing Xcode itself is up to the user (App Store).

After launching, take a screenshot and check that the app is on screen:

```bash
xcrun simctl io booted screenshot build/screen.png
```

The splash lasts a few seconds, then onboarding appears.

To open one screen directly, add `-route`: `picker`, `list`, `botlab`,
`chat:<id>` or `voice:<id>`, where id is `ava`, `june`, `nora`, `lumi` or
`stella`. `-tuner` shows the effects tuner handle on the right edge.

## Where things are

- `MusesExperts/App`: entry point, navigation and wave transitions (`AppModel`)
- `MusesExperts/Design`: colours, type, glass, shared native controls
- `MusesExperts/Model`: experts and their scripted replies, chat store, bot looks
- `MusesExperts/Effects`: wrappers around each effect kit, tuner, simulated voice
- `MusesExperts/Screens`: splash, onboarding, picker, list, chat, call, profile, Bot Lab
- `vendor/Libraries.dev`: modified effect kits, a local Swift package

New Swift files inside `MusesExperts/` join the target by themselves; do not edit
`project.pbxproj` for that.

## Before you change code

- Do not replace `vendor/Libraries.dev` with the upstream package. The app depends
  on local changes to it (listed in `THIRD_PARTY.md`).
- The distortion wave cannot draw UIKit-backed views (ScrollView, TextField). It is
  mounted only during a transition, and screens swap those views for plain SwiftUI
  when `\.inWave` is true. Keep that in any new screen.
- `VoiceGlowKit` and `VoiceRingKit` both define `VoiceMood` and `VoiceMeter`. Import
  each in its own file, as `GlowView.swift` and `RingView.swift` do.
- Content inside the wave loses its safe-area insets, so `RootView` adds them back.
- Judge motion in a Release build (`run.sh` makes one). Debug is much slower.
- Tuner and Bot Lab changes are not saved between launches. "Copy settings as Swift"
  in the tuner copies them.
