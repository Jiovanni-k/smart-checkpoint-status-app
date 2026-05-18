[![Review Assignment Due Date](https://classroom.github.com/assets/deadline-readme-button-22041afd0340ce965d47ae6ef1cefeee28c7c493a6346c4f15d667ab976d596c.svg)](https://classroom.github.com/a/29MMUzJx)
[![Open in Visual Studio Code](https://classroom.github.com/assets/open-in-vscode-2e0aaae1b6195c2367325f4f02e2d04e9abb55f0b24a779b69b11b9e10269abc.svg)](https://classroom.github.com/online_ide?assignment_repo_id=23902011&assignment_repo_type=AssignmentRepo)

# Smart Checkpoint Status App

A Flutter mobile application for real-time checkpoint status management. Users and administrators can view checkpoints on an interactive map and update directional status (Entrance / Exit) in real time using Cloud Firestore.

---

## Features

| Role | Capabilities |
|------|-------------|
| **Admin** | Google Sign-In · Add checkpoints (map long-press or coordinates) · Delete checkpoints · Override any status |
| **User** | Google Sign-In · View checkpoints on map · Update Entrance/Exit status via buttons |

**Checkpoint statuses:** Open 🟢 · Crowded 🟡 · Closed 🔴

**Standout features:**
- **Status history log** — every status change is stored in a Firestore subcollection (`checkpoints/{id}/history`) with timestamp and user, showing advanced data modelling.
- **Live snackbar** — a snackbar appears for all connected viewers the moment any status changes.
- **Marker clustering + legend** — nearby pins cluster at low zoom; a legend explains the colour coding.
- **Firestore security rules** — admin-only checkpoint creation/deletion; users may only update status fields.

---

## Tech Stack

- **Flutter** (Dart)
- **Firebase Authentication** — Google Sign-In
- **Cloud Firestore** — real-time database
- **Google Maps Flutter** — interactive map with coloured markers
- **Provider** — state management

---

## Project Structure

```
lib/
  main.dart                  # App entry point, Firebase init, AuthGate routing
  models/
    checkpoint_model.dart    # Checkpoint, AppUser, StatusHistoryEntry, CheckpointStatus enum
  services/
    auth_service.dart        # Google Sign-In, Firestore user sync, role detection
    firestore_service.dart   # Checkpoints stream, CRUD, status updates, history log
  providers/
    app_provider.dart        # ChangeNotifier — auth + Firestore state for the whole app
  screens/
    login_screen.dart        # Google Sign-In UI
    home_screen.dart         # Map view with checkpoint markers (Member 2)
    admin_screen.dart        # Admin panel — add/delete checkpoints, override status (Member 3)
```

---

## Setup Instructions

### Prerequisites

- Flutter SDK (3.x or later)
- Android Studio with an Android emulator (API 23+)
- A Firebase project with Firestore and Google Sign-In enabled

### 1. Clone the repository

```bash
git clone <repo-url>
cd final-project-absolutecinema/smart_checkpoint_app
```

### 2. Place `google-services.json`

Download `google-services.json` from your Firebase project console and copy it to:

```
smart_checkpoint_app/android/app/google-services.json
```

### 3. Install dependencies

```bash
flutter pub get
```

### 4. Apply Firestore Security Rules

Open the Firebase Console → Firestore → Rules, and paste the contents of `firestore.rules`.

### 5. Enable Google Sign-In

In the Firebase Console → Authentication → Sign-in method, enable **Google**.

### 6. Run on Android Emulator

```bash
flutter run
```

### 7. Set the first admin

After the first Google Sign-In, open Firestore in the Firebase Console, navigate to `users/{your-uid}`, and set `isAdmin: true`.

---

## Firestore Data Model

```
checkpoints/                    ← collection
  {checkpointId}/
    name: string
    latitude: number
    longitude: number
    entranceStatus: "open" | "closed" | "crowded"
    exitStatus:     "open" | "closed" | "crowded"
    lastUpdatedBy: string (email)
    lastUpdatedAt: timestamp
    history/                    ← subcollection (status history log)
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

---

## Screenshots

> _Screenshots will be added after the final UI is complete._

---

## Team — AbsoluteCinema

| Member | Role | Responsibilities |
|--------|------|-----------------|
| **Member 1** | Auth & Data Layer | Firebase setup · Data models · Auth service · Firestore service · Security rules · README |
| **Member 2** | Maps & Real-time UI | Google Maps · Coloured markers · Real-time stream · Status buttons · Live snackbar |
| **Member 3** | Admin Panel & Polish | Login/splash screen · Admin UI · Long-press to add · Status override · Marker clustering |

---

## Grading Checklist

- [x] Firebase Authentication (Google Sign-In)
- [x] Cloud Firestore real-time data
- [x] Google Maps with checkpoint markers
- [x] Admin vs user role detection
- [x] Firestore security rules (admin-only writes)
- [x] Status history log subcollection
- [x] Material Design 3 theme
- [x] Clean README with setup instructions
