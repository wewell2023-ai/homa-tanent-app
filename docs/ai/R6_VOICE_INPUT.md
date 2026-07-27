# R6 Resident Assistant Voice Input

## Scope

R6 adds voice input to the existing Resident Assistant only.

This is speech-to-text, not voice conversation, not text-to-speech, and not realtime voice AI.

The recognized text must flow through the same resident assistant pipeline that already exists:

- `ResidentAssistantScreen`
- `ResidentAssistantService`
- `POST /api/v1/building-os/chat`
- MySQL conversation history
- R1-R5 approval and action workflows
- existing streaming UX

## Architecture

The mobile app uses the native `speech_to_text` package on-device where supported.

Flow:

1. User taps the existing mic button.
2. The app requests speech / microphone permission if needed.
3. Native speech recognition starts on-device when available.
4. Partial transcription updates the composer continuously.
5. User stops dictation or silence ends the session.
6. The final recognized text remains in the composer.
7. The user edits, deletes, or appends text.
8. The user taps Send and the existing resident assistant chat flow runs.

There is no backend speech processing.

## Package

- Flutter package: `speech_to_text`
- Platform support: iOS and Android
- No OpenAI Whisper
- No cloud speech recognition

## Voice States

The screen models the following states:

- `Idle`
- `Listening`
- `Processing`
- `Ready`
- `Error`
- `PermissionDenied`
- `Unavailable`

State handling is local to the screen UI so the existing chat pipeline stays unchanged.

## Permissions

The voice layer handles these situations gracefully:

- microphone permission denied
- microphone permission restricted
- speech recognition unavailable
- speech recognition busy
- network unavailable when the platform reports it

The UI shows a friendly status message instead of crashing.

Platform setup required for release builds:

- iOS `Info.plist` includes `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription`
- Android `AndroidManifest.xml` includes `android.permission.RECORD_AUDIO`

## Supported Languages

The implementation is future-ready for locale selection.

Current behavior:

- tries the device locale first
- falls back to English
- supports French when available on device

## Offline Behavior

If the device supports offline speech recognition, the app allows it.

If the platform cannot provide on-device recognition, the UI reports the limitation.

The app does not fake recognition and does not attempt cloud fallback.

## UI Notes

The Resident Assistant composer keeps the existing mic button and message pipeline.

Voice interaction now:

- animates the mic state while listening
- updates the composer with live transcription
- preserves recognized text for editing
- keeps Send as an explicit confirmation step

## Test Coverage

Recommended widget coverage lives under `test/features/resident_assistant`.

Key cases:

- voice button starts listening
- permission denied state
- live transcription updates the composer
- edited voice text can still be sent through the existing pipeline
- streaming responses still render
- retry still works after failures

## Future Roadmap

Voice conversation can be added later without changing this architecture by introducing a separate voice assistant mode that still reuses the same resident assistant conversation/session model.

For now, R6 stays intentionally narrow:

- speech input only
- the same text chat route
- no assistant duplication
- no backend changes
