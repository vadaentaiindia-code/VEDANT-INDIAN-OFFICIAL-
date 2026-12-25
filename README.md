<div align="center">

# VEDANT AI

**Voice-First Autonomous AI Assistant for Android**

[![Flutter](https://shields.io)](https://flutter.dev)
[![Gemini AI](https://shields.io)](https://google.dev)
[![Platform](https://shields.io)](https://android.com)
[![Status](https://shields.io)]()

Talk naturally in **Hindi, English, or Hinglish** to automate tasks, control device hardware, build apps/websites on the fly, and hold hands-free AI conversations.

</div>

---

## Core Capabilities

### 1. Conversational Intelligence
* **Multilingual Voice Engine:** Seamless comprehension and replies in Hindi, English, and Hinglish via the Google Gemini API.
* **Hands-Free Wake Words:** Instant activation using *"Vedant"*, *"Jarvis"*, or *"Friday"*.
* **Dynamic Personas:** Switch between 6 distinct AI personalities (*Vedant, Jarvis, Friday, Vision, Ultron, Karen*).
* **Voice Studio:** Customize vocal pitch, speech rate, and voice profiles for each persona.
* **Persistent Memory Vault:** Saves and recalls user preferences, routines, and personal notes across sessions.

### 2. Hands-Free Device Automation
* **Smart Calling:** Fuzzy contact matching with Hindi-to-English transliteration support.
* **WhatsApp Automation:** Drafts messages, reads them aloud for confirmation, and auto-sends via Accessibility services.
* **System & Hardware Controls:** Hands-free control over flashlight, volume, alarms, timers, Bluetooth, and media playback.
* **App Launcher:** Open any installed application or Android system settings page via voice.

### 3. Built-in Productivity Suite
* **Camera Vision:** Capture or analyze images and ask real-time questions about what the camera sees.
* **Live Web & App Sandbox:** Generate functional HTML/CSS/JS web previews directly inside the app.
* **Searchable History:** Organized conversation archive with instant keyword lookup.

---

## Sample Voice Commands

* **Calling:** *"Amit ko phone lagao"* — Matches contact and dials automatically.
* **Messaging:** *"Neha ko WhatsApp bhejo ki main 10 minute mein pahunchunga"* — Confirms verbally before sending.
* **Media:** *"YouTube par trending gaane play karo"* — Launches YouTube with search results.
* **Utilities:** *"15 minute ka timer set karo"* / *"Flashlight on karo"* — Triggers native Android hardware APIs.
* **Memory:** *"Yaad rakhna meri meeting kal subah 10 baje hai"* — Commits note to local memory storage.

---

## Quick Start & APK Build

### Option A: Automated Cloud Build (Recommended)
1. Navigate to the **Actions** tab in this repository.
2. Select the **Build APK** workflow and trigger a run (or push a commit to `main`).
3. Download the compiled `jarvis-apk-<run-id>` artifact once the workflow completes.
4. Extract the ZIP archive, install `app-release.apk` on your Android device, and enter your **Gemini API Key** inside **App Settings**.

> **Tip for Seamless Updates:** Add a Base64-encoded keystore to repository secrets under `DEBUG_KEYSTORE_B64` so future APK builds install directly over older versions without data loss.

### Option B: Local Compilation
Ensure **Flutter SDK (Stable)** and **JDK 17** are installed on your machine:

```bash
flutter create --platforms=android --project-name vedant_ai .
flutter pub get
flutter run
```
*(Note: Ensure Android manifest permissions and native services from `.github/workflows/build.yml` are applied when building locally.)*

---

## Architecture Overview

```text
lib/
├── main.dart          # Application bootstrap & initialization
├── app_shell.dart     # Bottom navigation & primary layout frame
├── theme.dart         # Dark UI tokens, typography & color palette
├── models/            # Data schemas for chats, personas & voices
├── screens/           # UI views (Home, Chat, Tools, Settings, History)
├── services/          # Gemini client, TTS/STT engines & OS controllers
├── state/             # Reactive state management providers
└── widgets/           # Reusable glassmorphic & animated UI components
```

---

## Required Android Permissions

* **Microphone & Internet:** Real-time speech recognition and Gemini cloud processing.
* **Contacts & Phone:** Contact lookup and direct voice calling.
* **Camera & Storage:** Visual Q&A and media handling.
* **Alarms & Notifications:** Scheduling reminders and controlling active media players.
* **Accessibility Service (Optional):** Enables hands-free tapping of the WhatsApp *Send* button after verbal confirmation. *(Enable via Android Settings → Accessibility → VEDANT AI; allow restricted settings under App Info if greyed out).*

---

## Privacy & Security
* **Zero Hardcoded Secrets:** API keys remain strictly on the user's local device storage and are never bundled into the repository or APK.
* **Scoped Accessibility:** The accessibility service operates exclusively within WhatsApp to trigger message dispatch upon user confirmation.
* **On-Device Contact Indexing:** Contact matching runs locally on the phone without uploading your address book to external servers.

---

## Roadmap & Current Limitations
* Background wake-word detection while the screen is locked is currently under development.
* WhatsApp auto-send relies on UI layout nodes and may require updates following major WhatsApp UI redesigns.

---

<div align="center">
  <sub>Developed by <strong>VEDANT AI Company</strong> • All Rights Reserved</sub>
</div>
