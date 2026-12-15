# Third-party code

`vendor/Libraries.dev` is a trimmed copy of
[Libraries.dev](https://github.com/Jakubantalik/Libraries.dev) by Jakub Antalik,
commit `9194b0e`. It is used under the MIT License (`vendor/Libraries.dev/LICENSE`,
and a copy next to each kit).

Kits included: BorderBeamKit, ThinkingOrbsKit, VoiceGlowKit, BotAvatarsKit,
MetalFxKit, VoiceRingKit (with VoiceCore) and DistortionWavesKit.

MetalFxKit contains a port of the `liquidMetal` shader from
[Paper Shaders](https://github.com/paper-design/shaders), Copyright (c) Paper
Design, Inc., under the Apache License 2.0. See `NOTICE` and
`LICENSE-APACHE-2.0.txt` in `vendor/Libraries.dev/packages/metal-fx`.

## What was changed

- `Package.swift`: only the kits above are listed.
- BotAvatarsKit (`BotAvatar.swift`, `BotAvatarShapes.swift`,
  `BotAvatarTypes.swift`): six new bodies: heart, bubble, sparkle, home, duo, egg.
- DistortionWavesKit (`DistortionWave.swift`, `WaveFront.swift`): an `onCleared`
  callback, fired once the wave has crossed the screen.

## What was left out on purpose

- The Libraries.dev models and the kits that run them (Magnet, Voice position,
  Mood recognition). They have their own licence, with limits on redistribution.
- The `VoiceRingEmotion` module. Its files say they are adapted from private
  source whose licence must be checked before publishing.

Do not add either of them to this repository.
