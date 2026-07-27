# Mobile Operational UX & Offline Resilience

Lightweight hardening for the Flutter resident app — not an offline-first rewrite.

## Offline & cache

- **`OperationalCache`** (`shared_preferences`) stores last successful JSON lists for announcements, maintenance, reservations, notifications, and household data.
- **`fetchOperationalList`** tries the network first; on connection failure returns cached data and sets a stale flag.
- **`StaleDataBanner`**: “Connection lost. Showing your last available data.”
- **`OperationalShell`** (app `builder`): global offline hint when connectivity reports no network.

## Pull to refresh

**`OperationalRefreshScrollView`** — Cupertino sliver refresh with consistent bounce physics.

Used on: Home, Maintenance list, Reservations, Household. Notifications keeps its existing sliver refresh (same physics + stale banner).

## Navigation

- Tab screens wrapped in **`KeepAliveTab`** — preserves scroll and subtree state across tab switches.
- **`PageStorageKey`** on major lists for scroll restoration.
- Home bell → **`context.go`** alerts tab (avoids duplicate stack).
- Push deep links: dedup path, reset on login/logout, existing `PushDeepLinkHandler` location checks.

## Action feedback

- **`OperationalFeedback`** — short top banner + haptics (success / neutral / destructive).
- Used for reservation cancel, household invite/revoke, maintenance photo sheet pattern.

## Bottom sheets

- **`showOperationalActionSheet`** / **`showOperationalSheet`** — consistent spacing, cancel, destructive styling.

## Error copy

- **`operationalErrorMessage()`** — friendly network vs API messages; stale-aware wording.

## Key files

| Area | Path |
|------|------|
| Cache | `lib/core/cache/` |
| Connectivity | `lib/core/connectivity/connectivity_service.dart` |
| Feedback | `lib/core/operational_feedback.dart` |
| Refresh | `lib/widgets/operational_refresh.dart` |
| Shell | `lib/widgets/operational_shell.dart` |
| Sheets | `lib/widgets/operational_bottom_sheet.dart` |
