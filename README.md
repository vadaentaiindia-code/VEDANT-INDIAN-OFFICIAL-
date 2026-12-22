# VEDANT AI

A voice-first AI assistant for Android, built with Flutter. Speak in Hindi, English or Hinglish, and VEDANT AI answers, calls your contacts, opens apps, plays YouTube, drafts and sends WhatsApp messages, and controls timers and alarms.

> Status: actively developed. APKs are built automatically with GitHub Actions.

---

## Features

**Voice interaction**
- Talk to the assistant using the mic button or wake words: "Jarvis", "Friday" or "Vedant" (Hindi spellings also recognised).
- Hands-free mode that keeps listening after each reply.
- Multiple agent personas, each with its own voice, speech rate and pitch.
- Gemini-powered answers for open-ended questions.

**Phone and app control**
- Call by contact name, with Hindi transliteration, fuzzy matching and a dialer fallback when the match is ambiguous.
- Open YouTube, WhatsApp, Instagram and Facebook by voice.
- Play songs and videos by searching YouTube.
- Set timers and alarms.
- Media playback control through a notification listener.

**WhatsApp messaging with voice confirmation**
- Say: "Ravi ko WhatsApp par message bhejo main aa raha hoon".
- The assistant reads the message back and waits for "haan" (yes) or "cancel".
- On confirmation, the chat opens with the text pre-filled.
- Optional: with the Accessibility service enabled, the Send button is pressed automatically. Without it, you tap Send yourself.

**Other screens**
- Chat history with search, delete confirmation and long-press copy.
- Camera Vision (photo questions with Gemini).
- Messages card for SMS, WhatsApp and Instagram shortcuts.

## Example commands

| You say | What happens |
|---|---|
| "Ravi ko call karo" | Calls the best-matching contact |
| "YouTube par Arijit Singh ke gaane chalao" | Opens YouTube search results |
| "WhatsApp kholo" | Opens WhatsApp |
| "Ravi ko WhatsApp par message bhejo main aa raha hoon" | Reads it back, then opens the chat after "haan" |
| "Accessibility kholo" | Opens Android Accessibility settings |

## Tech stack

- Flutter (Android only)
- Dart packages: `shared_preferences`, `flutter_contacts`, `flutter_phone_direct_caller`, `android_intent_plus`, `url_launcher`, `flutter_media_controller`
- Google Gemini API for chat and vision
- Kotlin `AccessibilityService` for the optional auto-send feature
- GitHub Actions for CI builds

## Project structure

```
lib/
  main.dart
  models/
    voice_profiles.dart
  screens/
    history_screen.dart
    messages_screen.dart
    tools_screen.dart
    vision_screen.dart
    media_control_screen.dart
  services/
    clock_service.dart
    command_service.dart
    phone_service.dart
    social_service.dart
    voice_service.dart
    accessibility_bridge.dart
  state/
    assistant_state.dart
    chat_state.dart
.github/workflows/
  build.yml          # builds the release APK
```

The `android/` folder is generated during the CI build with `flutter create`, then patched with permissions, the notification listener and the Accessibility service.

## Getting started

**Requirements**
- Flutter (stable channel)
- Java 17
- A Google Gemini API key

**Build locally**

```bash
flutter pub get
flutter create --platforms=android --project-name jarvis_app .
flutter build apk --release --dart-define=GEMINI_API_KEY=YOUR_KEY
```

The local `android/` folder needs the same manifest changes as the CI workflow. For a repeatable build, use GitHub Actions.

**Build with GitHub Actions**

1. Open the repository **Settings → Secrets and variables → Actions**.
2. Add a secret named `GEMINI_API_KEY`.
3. Push to `main`, or run the **Build APK** workflow manually.
4. Download the APK from the run's **Artifacts** section.

## Permissions

| Permission | Why it is needed |
|---|---|
| Microphone | Voice commands and wake words |
| Contacts | Calling and messaging by name |
| Phone | Placing calls directly |
| Camera | Camera Vision |
| Notifications | Media control |
| Alarm | Setting alarms and timers |
| Accessibility (optional) | Pressing WhatsApp's Send button after you confirm |

## Enabling auto-send (optional)

1. Install the APK and say "Accessibility kholo".
2. Turn on **VEDANT AI** in Accessibility settings.
3. If the toggle is greyed out, open **Settings → Apps → VEDANT AI → ⋮ → Allow restricted settings**, then try again.

The service is limited to WhatsApp (`com.whatsapp`, `com.whatsapp.w4b`). It only presses the Send button, and only after you confirm by voice.

## Privacy

- Voice is processed by the device's speech recogniser and the configured Gemini API. Do not commit your API key.
- Contacts are read on the device to find a phone number, and are not uploaded by the app.
- The Accessibility service does not read or store messages.

## Known limitations

- Wake-word listening stops when the app goes to the background.
- Auto-send depends on WhatsApp's screen layout and may need updates after WhatsApp changes.
- Commenting and replying on social apps is not supported yet.

## Roadmap

- Background listening with a microphone foreground service
- Reminders by voice
- SMS sending with voice confirmation
- Startup splash animation

## Contributing

Issues and pull requests are welcome. Please describe the command you spoke, what the app did, and what you expected.

## License

Add your license here (for example MIT).

## Author

VEDANT AI Company
