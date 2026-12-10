# DivyaDrishti AI — Vedic Kundali, Palmistry & Personal AI Agent

**DivyaDrishti AI** is a cross-OS Flutter application (Android primary with external browser / deep-link authentication, plus Web & Desktop ready) for Indian Vedic Kundali (Jyotish), Horoscope, Palmistry (Hastarekha), Face & Samudrik Body Reading, and an on-device Personal AI Agent in **Gujarati (`gu-IN`)**, **Hindi (`hi-IN`)**, and **English (`en-IN`)**.

## Features

- **Language-First Experience**: Choose `ગુજરાતી (gu-IN)`, `हिन्दी (hi-IN)`, or `English (en-IN)` on launch; drives UI, Text-to-Speech (TTS), Speech-to-Text (STT), and AI prompts.
- **Browser Auth & Multi-AI Controller**:
  - External browser / Chrome Custom Tabs sign-in with deep-link callback (`divyadrishti://callback`).
  - Switchable AI controller between **Google Gemini** (`gemini-2.5-flash` with Vision), **DeepSeek** (`deepseek-chat`), and **Groq** (`llama-4-scout` with Vision), plus an **Offline / Demo Mode**.
- **30+ Question Voice-Guided Interview**:
  - 35 structured questions across Birth Details, Study/Job/Business, Family & Marriage, House/Assets/Expenses, Health/Religion/Physical Details, and 5 Photo Uploads (Left Palm, Right Palm, Full Body, Clear Face, optional Family Photo).
  - Questions are spoken aloud via TTS with replay, mute, and speed controls; answers can be spoken via STT or typed.
- **Offline Vedic Kundali Engine**:
  - Pure-Dart Sidereal (Nirayana) calculations with Chitra Paksha (Lahiri) Ayanamsa.
  - North Indian & South Indian charts (`D-1` Lagna, `D-9` Navamsha, `Chandra`), Janma Panchang, 120-year Vimshottari Mahadasha & Antardasha, Yogas & Doshas, and 36-point Ashtakoota Gun Milan.
- **On-Device Personal AI Agent & Follow-Up Chat**:
  - Stores all 30+ answers, photo references, Kundali calculations, and generated readings locally on-device (`AgentStorage`), enabling voice or text follow-up Q&A.

## Setup & Run Commands

```bash
# Install dependencies
flutter pub get

# Run static analysis & tests
flutter analyze
flutter test

# Run on connected Android device / emulator
flutter run

# Build Android Release APK
flutter build apk --release

# Build Google Play App Bundle (.aab)
flutter build appbundle --release
```

## Android Browser Login & Deep Link Flow

- Deep link scheme registered in `android/app/src/main/AndroidManifest.xml`:
  `divyadrishti://callback`
- External browser portals launched via `url_launcher` (`LaunchMode.externalApplication`), returning session parameters to `app_links` listener in `lib/services/auth_session_service.dart`.
