# Architecture — DivyaDrishti AI

## Module Layout

- `lib/models/`
  - `kundali_models.dart`: BirthProfile, PlanetPosition, PanchangInfo, MahadashaPeriod, AshtakootaResult, KundaliChartData.
  - `agent_models.dart`: AppLanguage, AIProviderType, AuthSession, InterviewQuestion, AgentReport, AgentChatMessage, UserAgentProfile.
- `lib/data/`
  - `vedic_constants.dart`: Rashis, Nakshatras, Tithis, Yogas, Karanas, Vimshottari Dasha sequence, planetary dignities.
  - `indian_cities.dart`: 69 Indian and international cities with coordinates and timezone offsets.
  - `interview_questions.dart`: 35-question localized interview flow (`gu-IN`, `hi-IN`, `en-IN`) with conditional branching.
  - `app_strings.dart`: Localized UI strings.
- `lib/engine/`
  - `astronomy_calc.dart`: Julian Day, Lahiri Ayanamsa, Sidereal Ascendant, Sun/Moon/Planetary longitudes, retrograde detection.
  - `kundali_engine.dart`: Full Kundali computation, Navamsha, Panchang, Vimshottari Dasha, Yogas/Doshas, Ashtakoota Milan.
- `lib/services/`
  - `voice_service.dart`: `FlutterTts` loud question narration & `SpeechToText` voice answer capture.
  - `auth_session_service.dart`: Browser OAuth/portal launcher + `divyadrishti://callback` deep-link listener + session persistence.
  - `ai_provider_service.dart`: Unified adapter for Gemini, DeepSeek, Groq, and offline synthesis fallback.
  - `agent_storage.dart`: Local on-device persistence of `UserAgentProfile` list via `shared_preferences`.

## Multi-Provider AI & Vision Pipeline

1. **Pre-Calculation**: `KundaliEngine.calculate()` computes exact Sidereal positions locally before any AI call.
2. **Vision Handling**:
   - **Gemini** (`gemini-2.5-flash`) & **Groq** (`llama-4-scout`): Encode captured palm, face, and body photos as base64 `inlineData` / `image_url` payloads.
   - **DeepSeek** (`deepseek-chat`): Text-only; the adapter notifies the user and sends structured photo metadata + Kundali data without failing.
3. **Offline Fallback**: If no API key is configured or a network error occurs, `AIProviderService` generates a localized deterministic report from the computed Kundali and answers.
