# Muses Experts

An iOS prototype of expert bots for Muses. Five experts, each with a character of
its own, and you can text or call any of them. Built in SwiftUI with Metal effects.

Replies and voices are simulated: no account, no API key, no network.

<p>
  <img src="docs/splash.jpg" width="19%" alt="Splash">
  <img src="docs/onboarding.jpg" width="19%" alt="Onboarding">
  <img src="docs/list.jpg" width="19%" alt="Your experts">
  <img src="docs/chat.jpg" width="19%" alt="Chat with Ava">
  <img src="docs/call.jpg" width="19%" alt="Call with Lumi">
</p>

[Українською](README.uk.md)

## What you need

- A Mac with [Xcode](https://apps.apple.com/app/xcode/id497799835) 26 or newer, opened at least once
- An iPhone simulator with iOS 26 or newer
- [Claude Code](https://claude.com/claude-code), if you want Claude to do the setup

It does not run on Windows or Linux. No Apple Developer account is needed.

## Run it with Claude

Open Claude Code in this folder and ask:

> Run this app in the simulator and show me a screenshot.

Claude reads `CLAUDE.md`, checks what is missing and starts the app. It may ask to
download the iOS simulator or the Metal Toolchain, which are large.

## Run it yourself

```bash
./run.sh
```

The first build takes a few minutes. You can also open `MusesExperts.xcodeproj` in
Xcode, pick an iPhone simulator and press Run.

## What to try

1. Watch the splash, then swipe through onboarding. The bots react to touch.
2. Pick your experts, and continue to the list.
3. Open a chat and send a message. Watch the bot think and the reply stream in.
4. Tap the name at the top of a chat for the expert's profile.
5. Start a call. The ring is the expert's voice, the glow at the bottom is yours.

To jump to a screen:

```bash
./run.sh -route chat:ava
```

Also `picker`, `list`, `voice:lumi` and `botlab`. The experts are `ava`, `june`,
`nora`, `lumi` and `stella`.

`botlab` is where the bots are designed: body, colour, face, material and motion.
`./run.sh -tuner` adds a handle on the right edge with live controls for every effect.

## On a real iPhone

There are haptics on a device, and the motion is smoother. A free Apple ID is enough:

1. Connect the iPhone, open the project in Xcode and select the MusesExperts target.
2. In Signing & Capabilities choose your team, and change the bundle identifier to
   something of your own.
3. Press Run, then trust the developer on the iPhone in Settings > General >
   VPN & Device Management.

With a free Apple ID the app stops opening after 7 days. Run it again to renew it.

## Licences

The effect kits in `vendor/` are open source; see [THIRD_PARTY.md](THIRD_PARTY.md).
No licence is granted for the app's own code and design.
