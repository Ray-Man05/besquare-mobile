# BeSquare (Flutter app)

Attendance management for FST Marrakech. The app talks directly to the Firebase
project **BeSquare** (`besquare-smart-attendance`): Firebase Auth for sign-in,
Cloud Firestore for the data, synced in real time.

## Where things are

| Path | Role |
|---|---|
| `lib/firebase_options.dart` | Client config of the iOS and Android apps registered in BeSquare. These keys are public; access is controlled by the rules. |
| `lib/state/app_state.dart` | Every Firebase read and write: sign-in, real-time listeners, business rules. |
| `lib/models/` | One class per Firestore document, with `fromMap` / `toMap`. |
| `../../firebase/firestore.rules` | Who can read and write what. |
| `../../firebase/seed.mjs` | Demo accounts and data. |

## Firestore collections

| Collection | Document id | Written by |
|---|---|---|
| `users` | Firebase Auth uid | admin (each user can change their own `biometricConsent`) |
| `classes` | auto | admin |
| `sessions` | auto | the session's teacher |
| `attendance` | `{sessionId}_{studentId}` | the session's teacher |
| `complaints` | auto | the student files it, the teacher decides |
| `notifications` | auto | teachers and admin; a student only to alert the teacher of their complaint |

A student only receives their own attendance, complaints and notifications.
An account without a `users` profile can't read anything.

## Firebase setup (once)

Commands run from the repository root.

1. Console → Authentication → Sign-in method: enable **Email/Password**.
2. Console → Firestore: create the `(default)` database.
3. Deploy the rules (Firebase CLI, after `firebase login`):

   ```sh
   cd firebase && firebase deploy --only firestore:rules
   ```

4. Create the demo accounts and data. The key comes from Project settings →
   Service accounts → Generate new private key. It gives admin access: keep it
   outside the repo.

   ```sh
   DEMO_PASSWORD='…' node firebase/seed.mjs path/to/service-account.json
   ```

   Add `--reset` to empty the collections first. The accounts are
   `admin@example.ma`, `prof@example.ma`, `benbrahim@example.ma` and one per
   student (`salmane@example.ma`, …), all with `DEMO_PASSWORD`.

After that, the admin creates accounts from the app (Users tab). Deleting a
user in the app removes their profile and data; their sign-in account stays in
Authentication until it is deleted from the console.

## Run

```sh
flutter pub get
open -a Simulator
flutter run
```

## Service IA

The face scan (teacher) and the face enrollment (student profile) call the AI
service in `../../ai-service` (see its README to start it). Without an address
they show "Service IA non configuré" and call nothing. The voice roll call runs
on the phone's speech recognition and doesn't need the service.

```sh
flutter run --dart-define=AI_BASE_URL=http://127.0.0.1:8000
```

- Every call carries the signed-in user's Firebase ID token.
- If the service sets `AI_API_KEY`, add `--dart-define=AI_API_KEY=…`; it's sent
  as `X-API-Key`.
- `127.0.0.1` works from the iOS simulator. A phone needs the Mac's LAN address
  (`http://192.168.x.y:8000`) and the service started with `--host 0.0.0.0`.
  Android allows plain HTTP in debug builds only.
