# HoopZone Mobile

Flutter mobile application for iOS and Android.

## Setup

1. Ensure Flutter SDK (`>=3.3.0`) is installed, then generate the iOS and Android platform runners if not already present:

```bash
flutter create --platforms=ios,android .
```

2. Install dependencies:

```bash
flutter pub get
```

3. Run the app (ensure the backend API is running on port `4000`):

- **iOS Simulator:**
  ```bash
  flutter run
  ```
- **Android Emulator** (uses `10.0.2.2` to reach host `localhost`):
  ```bash
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api
  ```
