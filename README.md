# Building Management App

Flutter mobile client for the Laravel building-management API (Sanctum auth).

## Stack

- **State:** Riverpod
- **HTTP:** Dio (bearer token + 401 handling)
- **Routing:** go_router (auth redirects, tab shell)
- **Models:** Freezed + json_serializable

## Run

```bash
flutter pub get
dart run build_runner build
flutter run --dart-define=API_BASE_URL=https://management-api.myhoma.ca/api/v1
```

For iOS Simulator pointing at a Mac-hosted Laravel API:

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

## Project layout

```
lib/
├── core/           # App widget, theme, auth events
├── config/         # Env (API base URL)
├── routes/         # GoRouter
├── services/       # Token storage, Dio
├── shared/         # JSON helpers
├── widgets/        # Shared UI
├── models/         # User, ApiError
└── features/       # auth, buildings, units, notifications, profile, …
```

## Auth API (Laravel)

| Method | Path |
|--------|------|
| POST | `/auth/login` |
| POST | `/auth/register` |
| POST | `/auth/logout` |
| GET | `/auth/me` |

Token is stored in **flutter_secure_storage** and sent as `Authorization: Bearer …`.
