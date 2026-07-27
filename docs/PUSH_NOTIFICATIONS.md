# Push notifications (resident app)

Operational alerts for maintenance, reservations, announcements, household, and visitor parking. Not marketing.

## Quick setup

1. **Firebase project** — enable Cloud Messaging; add iOS (APNs) and Android apps.

2. **FlutterFire** (generates `lib/firebase_options.dart` and native config):

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

3. **Backend** — see `building-management-backend/docs/PUSH_NOTIFICATIONS.md` for Laravel env, service account, and queue worker.

4. **Run with push enabled:**

   ```bash
   flutter run --dart-define=FIREBASE_ENABLED=true
   ```

## What the app does

- Registers FCM token after login (`POST /api/v1/push/register-token`)
- Removes token on logout
- Foreground: local notification banner; tap uses `deep_link` in payload
- Background / terminated: tap routes via `PushDeepLinkHandler` + `go_router`
- **Alerts** tab and home bell show unread in-app count (`GET /api/v1/notifications/unread-count`)
- **App icon badge** syncs via `app_badge_plus` when supported
- Inbox grouped **Today / Yesterday / Earlier**; swipe to mark read; type icons
- Deep links validated before navigation; missing resources → `/resource-unavailable`
- Settings: push categories + security; email toggles shown as “coming soon”

## Deep links (examples)

| Path | Screen |
|------|--------|
| `/maintenance/:id` | Maintenance detail |
| `/announcements/:id` | Announcement detail |
| `/amenities/...` | Amenities / reservations |
| `/visitor-parking/:id` | Visitor pass detail |
| `/units` | Units / household |

## Troubleshooting

- No push on device: confirm `FIREBASE_ENABLED=true`, backend `FIREBASE_ENABLED=true`, queue worker running, and user push settings enabled.
- iOS: Push capability in Xcode + APNs key in Firebase Console.
- Placeholder `firebase_options.dart`: run `flutterfire configure`.
