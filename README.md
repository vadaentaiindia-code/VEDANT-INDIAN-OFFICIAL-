# VEDANT AI

A voice-first AI assistant for Android, built with Flutter. Talk to it in Hindi, English or Hinglish to get answers, call contacts, open apps, send WhatsApp messages and control your phone.

> **Status:** in active development.

## Features

**Assistant**
- Chat and voice conversations powered by the Google Gemini API
- Wake words ("Jarvis", "Friday", "Vedant") and hands-free mode
- Six personas: Vedant, Jarvis, Friday, Vision, Ultron and Karen
- Voice Studio to choose the phone voice, pitch and speed for Jarvis and Friday
- Smart Memory: save and remove things you want the assistant to remember

**Phone control**
- Call by contact name, with Hindi transliteration and fuzzy matching
- Send WhatsApp messages, with spoken confirmation first
- Set alarms and timers
- Control torch, volume and media playback
- Open apps and system settings

**Tools**
- Camera Vision: ask questions about a photo
- App Builder and Website Builder, with live website preview
- Chat history with search

Some personas and tools sit behind a premium screen. It currently unlocks for free for testing; no payment is integrated.

## Example commands

| Say | Result |
|---|---|
| `Ravi ko call karo` | Calls the matching contact |
| `Ravi ko WhatsApp par message bhejo main aa raha hoon` | Reads the message back, then waits for "haan" or "cancel" |
| `YouTube par Arijit Singh ke gaane chalao` | Opens YouTube search results |
| `10 minute baad alarm lagao` | Sets an alarm 10 minutes from now |
| `Torch on karo` | Turns on the flashlight |
| `Gaana pause karo` | Pauses media playback |
| `Yaad rakho mujhe chai pasand hai` | Saves a memory |

## Getting started

### Build with GitHub Actions (recommended)

1. Push to the `main` branch, or run the **Build APK** workflow from the **Actions** tab.
2. Open the finished run and download the `jarvis-apk-<run number>` artifact.
3. Unzip it and install `app-release.apk`.
4. In the app, open **Settings → Gemini API key** and paste your key.

The key is stored on the device and is not built into the APK.

### Optional: consistent signing key

Without a fixed key, a new APK may not install over an older one. To fix this, add a repository secret named `DEBUG_KEYSTORE_B64` containing a Base64-encoded Android debug keystore. This key is for testing only, not for store releases.

### Local development

Requires Flutter (stable) and Java 17.

```bash
flutter create --platforms=android --project-name jarvis_app .
flutter pub get
flutter run
```

The permissions and native Android services are added by the CI workflow. A local build needs the same changes from `.github/workflows/build.yml`.

## Project structure

```
lib/
├── main.dart        App entry point
├── app_shell.dart   Navigation shell
├── theme.dart       Colours and text styles
├── models/          Messages, personas, voice profiles
├── screens/         App screens
├── services/        Gemini, speech, commands, phone control
├── state/           App state
└── widgets/         Shared UI components
.github/workflows/
└── build.yml        Builds the release APK
```

The `android/` folder is generated during the CI build.

## Permissions

| Permission | Used for |
|---|---|
| Internet | Gemini requests |
| Microphone | Voice commands and wake words |
| Contacts | Calling and messaging by name |
| Phone | Placing calls |
| Camera | Camera Vision |
| Bluetooth | Bluetooth features |
| Alarm | Alarms and timers |
| Notifications and notification access | Media control |
| Accessibility (optional) | Pressing WhatsApp's Send button after you confirm |

### Enabling auto-send

Say `Accessibility kholo` and turn on **VEDANT AI**. If the switch is greyed out, go to **Settings → Apps → VEDANT AI → ⋮ → Allow restricted settings** and try again. Without this, you tap Send yourself.

## Privacy

- Chat messages, saved memories and photos you ask about are sent to the Google Gemini API. Text may also be sent there to generate speech.
- Speech recognition is handled by the phone's speech service.
- Contacts are searched on the device to find a number.
- The Accessibility service is limited to WhatsApp and is used only to press Send.
- Never commit your API key to the repository.

## Known limitations

- Wake words do not work while the app is in the background.
- Auto-send may stop working if WhatsApp changes its layout.
- Commenting and replying on social apps is not supported.

## License

No license has been specified yet. All rights are reserved by the author.

## Author

VEDANT AI Company
