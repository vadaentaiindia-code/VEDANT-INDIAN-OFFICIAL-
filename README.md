<div align="center">

<img src="assets/icon.png" width="120" alt="VEDANT AI icon">

# VEDANT AI

**A voice-first AI assistant for Android that talks and acts in Hindi, English and Hinglish**

[![Build APK](https://github.com/vadaentaiindia-code/VEDANT-INDIAN-OFFICIAL-/actions/workflows/build.yml/badge.svg)](https://github.com/vadaentaiindia-code/VEDANT-INDIAN-OFFICIAL-/actions/workflows/build.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.50.4-02569B?logo=flutter&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![AI](https://img.shields.io/badge/AI-Google%20Gemini-8E75B2?logo=googlegemini&logoColor=white)

[Features](#features) · [Voice commands](#voice-commands) · [Install](#install) · [Setup](#first-time-setup) · [Privacy](#privacy-and-safety) · [Roadmap](#roadmap)

</div>

---

## Overview

VEDANT AI is a Flutter app that turns spoken requests into real actions on your phone. Common commands such as torch, alarms, calls and music run directly on the device. Everything else goes to Google Gemini, which can answer questions or call the app's built-in tools.

## Features

| Area | What it does |
| :-- | :-- |
| **Conversation** | Voice and text chat, hands-free mode, searchable history, six personas, adjustable voices (Voice Studio) and themes |
| **Wake word** | Say "Vedant" inside the app, or turn on background listening, which detects the word offline |
| **AI agent** | Gemini function calling for calls, messages, alarms, reminders, memory, apps, settings, music and maps, including two-step requests |
| **Calls and messages** | Calls contacts by name; prepares WhatsApp messages and asks before sending |
| **Alarms and reminders** | Alarms, timers and dated reminders; reminders are restored after a phone restart |
| **Device control** | Torch, volume, app launcher and shortcuts to Wi-Fi, Bluetooth, location and other settings |
| **Music** | Play a song on YouTube by name; pause, resume, next and previous |
| **Screen control** | Reads the screen aloud, scrolls, goes back or home, and taps a button you name |
| **Daily briefing** | Time, date, battery, reminders, next alarm and saved notes in one answer |
| **Memory** | Remembers what you ask it to, and lets you view or delete it |
| **Creative tools** | Camera Vision (ask about a photo), Website Builder with live preview, App Builder for Flutter code |

The Vedant persona is free. The other personas are behind a **Premium (test mode)** switch in Settings. No payment is involved.

## Voice commands

| You say | What happens |
| :-- | :-- |
| *"Amit ko call karo"* | Calls the matching contact |
| *"Neha ko WhatsApp message bhejo ki main 10 minute me aa raha hoon"* | Reads the message back, waits for *"Haan"*, then sends (needs Accessibility; otherwise you press Send) |
| *"Kesariya gaana chalao"* | Searches YouTube and plays the first video |
| *"Gaana roko"* / *"Agla gaana"* | Controls whatever is playing |
| *"Subah 6 baje ka alarm lagao"* | Sets an alarm |
| *"5 minute ka timer lagao"* | Starts a timer |
| *"Kal shaam 5 baje dawai yaad dilana"* | Saves a reminder |
| *"Torch jalao"* / *"Volume 50 percent karo"* | Changes it immediately |
| *"Calculator kholo"* | Opens any installed app |
| *"WiFi on karo"* | Opens the internet panel so you can switch it |
| *"Battery kitni hai"* / *"Aaj ka update do"* | Tells you the status |
| *"Screen padho"* / *"Neeche scroll karo"* / *"Like button dabao"* | Works with the app on screen |
| *"Yaad rakhna meri meeting Monday ko hai"* | Saves it to memory |
| *"Torch jalao aur volume kam karo"* | The AI agent does both |

## Install

1. Open the **[Actions](https://github.com/vadaentaiindia-code/VEDANT-INDIAN-OFFICIAL-/actions)** tab and wait for the latest **Build APK** run to turn green. Every push to `main` starts one.
2. Open that run and download the artifact named `jarvis-apk-<build number>`.
3. Unzip it and install `app-release.apk` on your phone.

> **Updating without uninstalling:** add a repository secret named `DEBUG_KEYSTORE_B64` (a Base64 keystore with alias `androiddebugkey`). Every build is then signed with the same key and installs over the previous one. Keep that keystore private and never commit it.

## First-time setup

1. **Gemini API key:** create one in [Google AI Studio](https://aistudio.google.com/apikey), then paste it in **Settings → Gemini API key** inside the app.
2. **Permissions:** open the permissions card in Settings and allow what you want to use.

| Permission | Used for |
| :-- | :-- |
| Microphone | Listening to you |
| Contacts and Phone | Calling and messaging by name |
| Camera | Camera Vision |
| Notifications | Reminders and the background listening notice |
| Display over other apps | Opening the app when you say "Vedant" in the background |
| Accessibility (optional) | Screen control, WhatsApp send, YouTube auto-play |
| Battery exemption (optional) | Keeping background listening alive |
| Default assistant (optional) | Opening VEDANT AI with the assistant button or gesture |

**If Accessibility is greyed out** ("Restricted setting"): open the phone's **App info** for VEDANT AI, tap the menu at the top right, choose **Allow restricted settings**, then turn Accessibility on. The wording differs between phone brands.

**Wake word (optional):** in Settings, turn on **Wake word** to listen while the app is open, or **Screen band ho tab bhi suno** to listen in the background. Background listening uses more battery.

## Privacy and safety

**What stays on your phone**
- Background wake-word detection runs offline ([Vosk](https://alphacephei.com/vosk/) Hindi model).
- Your contact list is searched on the device and is not uploaded.
- Text read from your screen is spoken by the phone's own voice engine and is not sent to Gemini.
- Your Gemini API key is entered in the app and saved on the phone. It is not part of this repository.

**What goes to Google**
- Questions handled by the AI, with recent chat context and your saved memories.
- Photos you send to Camera Vision.
- Replies spoken with the Gemini voice.
- On the Gemini free tier, Google may use this content to improve its products. Do not share sensitive information.
- Speech-to-text uses your phone's speech service, which may also process audio online.

**Safety rules**
- The app asks *"Haan ya cancel"* before calling through the AI agent, sending a WhatsApp message or deleting reminders.
- Screen control skips apps it recognises as banking or payment apps, and password fields. Detection is based on names, so it is not a guarantee.
- It does not tap buttons that look like pay, order or delete.

## Known limitations

- Android does not let apps switch Wi-Fi, Bluetooth or mobile data silently, so the app opens the right panel instead.
- Screen control and auto-play depend on how each app draws its screen. An app update can break them.
- Without YouTube Premium, playback stops when you leave YouTube.
- If the phone is locked, saying "Vedant" asks you to unlock first.
- After a phone restart, open the app once to resume background listening.
- Some phone brands stop background apps aggressively. Turn off battery optimisation for VEDANT AI.
- This is a personal-use build. It is not published on the Play Store.

## Roadmap

- Longer multi-step tasks
- Weather in the daily briefing
- Floating assistant orb
- Notification reading
- Interrupting the assistant while it speaks

## For developers

```text
lib/
├── main.dart          App start-up
├── app_shell.dart     Navigation frame
├── theme.dart         Colours and typography
├── models/            Messages, personas, voice profiles
├── screens/           Home, chat, tools, settings and more
├── services/          Gemini, agent tools, voice, phone and screen control
├── state/             App state (provider)
└── widgets/           Reusable UI
```

The native Android pieces (wake-word service, accessibility service, reminders, permissions) are generated by [`.github/workflows/build.yml`](.github/workflows/build.yml). A local `flutter run` therefore does not include them; use the Actions build for the full app.

```bash
flutter create --platforms=android --project-name jarvis_app .
flutter pub get
flutter run
```

---

<div align="center">
<sub>Developed by <strong>VEDANT AI Company</strong> · All rights reserved</sub>
</div>
