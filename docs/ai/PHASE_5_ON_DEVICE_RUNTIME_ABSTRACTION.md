# Phase 5 On-Device Runtime Abstraction

This document describes the current local AI baseline in the Flutter app as of Phase 5. It is intentionally read-only-safe and does not wire any real external AI provider or native on-device model runtime.

## Current AI Entry Points

- `lib/features/ai/local_ai/presentation/local_ai_debug_page.dart`
- `lib/features/ai/local_ai/domain/local_ai_runtime.dart`
- `lib/features/ai/local_ai/domain/ai_route_decider.dart`
- `lib/features/ai/local_ai/domain/local_intent_detector.dart`
- `lib/features/ai/local_ai/domain/local_rag_search_service.dart`
- `lib/features/ai/local_ai/data/local_knowledge_api_client.dart`
- `lib/features/ai/local_ai/data/local_knowledge_store.dart`

The debug page is the primary manual entry point for checking local AI state, syncing the local pack, and exercising the local routing path.

## Current Provider Clients

- `OnDeviceModelRuntime`
- `MockOnDeviceModelRuntime`
- `UnavailableOnDeviceModelRuntime`

Selection is handled by `OnDeviceModelRuntimeSelector` and exposed through:

- `onDeviceModelRuntimeSelectorProvider`
- `onDeviceModelRuntimeProvider`

## Current Provider Routing Behavior

- `LOCAL_MODEL_ENABLED` controls whether local model execution is enabled.
- `LOCAL_MODEL_RUNTIME_TYPE` selects the runtime implementation.
- Current default runtime type is `mock`.
- If local model execution is disabled, the selector returns `UnavailableOnDeviceModelRuntime`.
- If the runtime type is unknown or not implemented, the selector also returns `UnavailableOnDeviceModelRuntime`.

The current selector does not load any real model backend. It only resolves to a mock runtime or an unavailable runtime.

## Current Fallback Behavior

- Cloud-routed requests continue to bypass the local model runtime entirely.
- Local-routed requests first try the on-device model runtime.
- If the runtime is unavailable, not ready, throws, or returns empty text, `LocalAiRuntime` falls back to the existing extractive local answer path.
- Action-oriented or cloud-required requests remain cloud-routed and do not use the on-device runtime.

## Current RAG Status

- Local RAG is still keyword/excerpt based.
- The local pack is loaded from the offline store and searched through `LocalRagSearchService`.
- Search results are used as grounding context for the local model runtime when the route is `LOCAL`.
- The current implementation does not use vector embeddings or a live ANN/vector database.
- The current implementation does not use an external retrieval service.

## Current Action Approval / Execution Flow

- `LocalIntentDetector` identifies whether the request looks like a read-only question or an action request.
- `AiRouteDecider` chooses between local and cloud handling.
- Requests that imply actions, mutations, approvals, or cloud-only validation are routed to cloud.
- The local runtime never executes actions.
- The debug baseline preserves the approval boundary by keeping action-oriented requests on the cloud path.

## External AI Provider Status

- No live external AI provider is currently wired.
- No OpenAI, Gemini, Anthropic, Ollama, or similar provider is integrated in this phase.
- The current baseline only documents the architecture and exercises the read-only-safe local routing path.

## Test Commands

Run the focused baseline tests:

```bash
flutter test test/features/ai/local_ai/on_device_model_runtime_test.dart
flutter test test/features/ai/local_ai/on_device_model_runtime_selector_test.dart
flutter test test/features/ai/local_ai/local_ai_runtime_test.dart
```

Run the broader local AI slice:

```bash
flutter test test/features/ai/local_ai
flutter test
```

## Phase 5 Notes

- This phase adds an abstraction layer so a real on-device runtime can be introduced later.
- The current mock runtime is deterministic and safe for tests.
- The app behavior remains unchanged for cloud-routed and action-oriented requests.
