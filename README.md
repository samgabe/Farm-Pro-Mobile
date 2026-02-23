# FarmPro Mobile (Flutter)

Mobile app scaffold for FarmPro using Flutter.

## Current baseline implemented
- Auth:
  - Login (`/api/auth/login`)
  - Register (`/api/auth/register`)
  - Secure token/session persistence (`flutter_secure_storage`)
- Dashboard:
  - Summary cards from `/api/dashboard`
  - Operational insights from `/api/insights`
  - Ration insight summary from `/api/ml/insights?days=90`
- Full module routes with live backend data:
  - Animals, Health, Breeding, Production, Feeding, Expenses, Sales, Reports, Users

## Framework and architecture
- Framework: Flutter
- State: Riverpod (`flutter_riverpod`)
- Routing: `go_router`
- HTTP: `dio`
- Secure local storage: `flutter_secure_storage`

## Configure API base URL

API URL is provided via Dart define (`API_BASE_URL`).

Cloud backend:

```bash
flutter run --dart-define=API_BASE_URL=https://farmpro-api-18342609046.us-central1.run.app
```

Android emulator local backend:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

iOS simulator local backend:

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8080
```

## Run

```bash
cd mobile
flutter create .
flutter pub get
flutter pub run flutter_launcher_icons
flutter run --dart-define=API_BASE_URL=https://farmpro-api-18342609046.us-central1.run.app
```

`flutter create .` can be skipped after the first run; it generates platform folders (`android/`, `ios/`, etc.) around this app code.

## Module mirroring plan (web -> mobile)
Next enhancement phase:
1. CRUD forms in each module (not only list/summary views)
2. Offline-first sync queue for field operations
3. Charts, filters, and saved views per module


# 1) Point Flutter explicitly to your SDK
flutter config --android-sdk /usr/lib/android-sdk

# 2) Ensure required folders exist
sudo mkdir -p /usr/lib/android-sdk/licenses /usr/lib/android-sdk/platforms /usr/lib/android-sdk/ndk

# 3) Accept licenses + install required components (as root, since SDK is in /usr/lib)
yes | sudo sdkmanager --sdk_root=/usr/lib/android-sdk --licenses
sudo sdkmanager --sdk_root=/usr/lib/android-sdk \
  "platform-tools" \
  "platforms;android-35" \
  "build-tools;35.0.0" \
  "ndk;28.2.13676358"

# 4) Re-check
flutter doctor -v


# Install the exact missing platform as root
sudo sdkmanager --sdk_root=/usr/lib/android-sdk "platforms;android-36"

# (optional but recommended)
sudo sdkmanager --sdk_root=/usr/lib/android-sdk "build-tools;36.0.0" "platform-tools"

cd ~/Desktop/FarmPro/mobile
flutter run -d M2004J19C --dart-define=API_BASE_URL=https://farmpro-api-18342609046.us-central1.run.app

sudo chown -R "$USER":"$USER" /usr/lib/android-sdk
