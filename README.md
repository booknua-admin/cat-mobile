# Meow Mobile - Cat Mom's Telco App

A Flutter application designed specifically for cat moms, combining unlimited data plans with cat insurance at just $30/mo.

## Features

- 🐱 Onboarding with Apple/Google Sign-in
- 😺 Personalized cat content based on interests
- 🔍 Mochi AI Assistant for cat-related queries
- 📱 Reddit thread aggregation for cat care info
- 💜 Beautiful purple-themed UI

## Prerequisites

- Flutter SDK (3.0.0 or higher)
- Dart SDK
- Xcode (for iOS development)
- Android Studio (for Android development)

## Installation

1. Install Flutter from https://flutter.dev/docs/get-started/install

2. Clone this repository:
```bash
git clone <your-repo-url>
cd cat-mobile
```

3. Install dependencies:
```bash
flutter pub get
```

## Running the App

### iOS Simulator
```bash
flutter run -d ios
```

### Android Emulator
```bash
flutter run -d android
```

### Web (Chrome)
```bash
flutter run -d chrome
```

### List available devices
```bash
flutter devices
```

## Build for Production

### iOS
```bash
flutter build ios
```

### Android
```bash
flutter build apk
```

## Project Structure

```
lib/
├── main.dart              # App entry point
├── screens/
│   ├── onboarding_screen.dart     # Sign-in/Sign-up
│   ├── cat_personalization_screen.dart  # Interest selection
│   └── search_screen.dart         # Mochi AI chat
└── models/              # Data models (future)
    widgets/             # Reusable widgets (future)
    services/            # API services (future)
    utils/               # Utilities (future)
```

## Troubleshooting

If you encounter issues:

1. Clean the project:
```bash
flutter clean
flutter pub get
```

2. Check Flutter doctor:
```bash
flutter doctor
```

3. Update Flutter:
```bash
flutter upgrade
```

## License

Copyright 2024 Meow Mobile. All rights reserved.