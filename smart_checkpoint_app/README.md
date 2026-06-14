# Smart Checkpoint Status App

A Flutter mobile application for monitoring and managing checkpoint status in real time. The app combines Firebase Authentication, Cloud Firestore, and Google Maps to let users view checkpoints on a live map and update entrance or exit conditions as they change.

The project is designed around a practical field-operations use case: keeping checkpoint information current, visible, and easy to manage from a mobile device.

## Features

### User Experience

- Google Sign-In authentication
- Interactive Google Map with checkpoint markers
- Real-time checkpoint status updates through Cloud Firestore
- Separate entrance and exit status tracking
- Clear status indicators for open, crowded, and closed checkpoints
- Live snackbar notifications when checkpoint conditions change

### Admin Capabilities

- Role-based admin access
- Add new checkpoints using map interaction or coordinates
- Delete existing checkpoints
- Override checkpoint entrance and exit statuses
- Manage operational checkpoint data from inside the app

### Data and Security

- Firestore-backed real-time synchronization
- Status history log for every checkpoint update
- User profile synchronization in Firestore
- Firestore security rules for role-based access control
- Admin-only checkpoint creation and deletion

## Tech Stack

- **Flutter** and **Dart** for cross-platform mobile development
- **Firebase Authentication** for Google Sign-In
- **Cloud Firestore** for real-time data storage
- **Google Maps Flutter** for map-based checkpoint visualization
- **Provider** for application state management
- **Material Design 3** for the app interface

## Project Structure

```text
lib/
  main.dart                  # App entry point, Firebase initialization, auth routing
  models/
    checkpoint_model.dart    # Checkpoint, user, history, and status models
  services/
    auth_service.dart        # Google Sign-In, user sync, role detection
    firestore_service.dart   # Checkpoint streams, CRUD operations, status history
  providers/
    app_provider.dart        # Central app state management
  screens/
    login_screen.dart        # Authentication screen
    home_screen.dart         # Map view and checkpoint status updates
    admin_screen.dart        # Admin checkpoint management
```

## Firestore Data Model

```text
checkpoints/
  {checkpointId}/
    name: string
    latitude: number
    longitude: number
    entranceStatus: "open" | "closed" | "crowded"
    exitStatus: "open" | "closed" | "crowded"
    lastUpdatedBy: string
    lastUpdatedAt: timestamp
    history/
      {historyId}/
        direction: "entrance" | "exit"
        status: string
        updatedBy: string
        updatedAt: timestamp

users/
  {uid}/
    email: string
    displayName: string
    photoURL: string
    isAdmin: boolean
```

## Getting Started

### Prerequisites

- Flutter SDK 3.x or later
- Android Studio or another Flutter-compatible IDE
- Android emulator or physical Android device
- Firebase project with:
  - Authentication enabled
  - Google Sign-In enabled
  - Cloud Firestore enabled

### Installation

1. Clone the repository:

```bash
git clone <repo-url>
cd smart_checkpoint_app
```

2. Install dependencies:

```bash
flutter pub get
```

3. Add Firebase configuration:

Download `google-services.json` from the Firebase Console and place it at:

```text
android/app/google-services.json
```

4. Apply Firestore security rules:

Copy the contents of `firestore.rules` into the Firestore Rules section of the Firebase Console.

5. Run the app:

```bash
flutter run
```

## Admin Setup

After signing in for the first time, a user document is created in Firestore under `users/{uid}`. To grant admin access, update that document and set:

```text
isAdmin: true
```

## Core Workflow

1. Users sign in with Google.
2. The app loads checkpoint data from Firestore in real time.
3. Checkpoints appear on Google Maps with color-coded status markers.
4. Users update entrance or exit status when conditions change.
5. Each update is stored in the checkpoint history subcollection.
6. Admin users can add, delete, or override checkpoint records.

## Status Types

| Status | Meaning |
|--------|---------|
| Open | Checkpoint is operating normally |
| Crowded | Checkpoint is active but experiencing delays |
| Closed | Checkpoint is currently unavailable |

## Highlights

- Real-time map-based operational dashboard
- Role-aware user and admin flows
- Structured Firestore data model with historical tracking
- Secure access rules for sensitive checkpoint management
- Clean Flutter architecture with separated models, services, providers, and screens

## Future Improvements

- Add push notifications for important checkpoint changes
- Add filtering by checkpoint status
- Add search support for checkpoint names or regions
- Add analytics for historical checkpoint congestion patterns
- Add iOS Firebase configuration

## License

This project is available for portfolio and educational use.
