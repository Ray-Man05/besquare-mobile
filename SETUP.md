# Install BeSquare

Everything heavy (packages, build files, AI models) stays out of this repository. The commands below bring it back.

## 1. Tools

| Tool | Version | Needed for |
|---|---|---|
| [Flutter](https://docs.flutter.dev/get-started/install) | 3.50.2 | the app |
| Android Studio, or Xcode on a Mac | recent | running the app on Android or iPhone |
| CMake | 3.15 or newer | compiling OpenCV, the face library |
| [uv](https://docs.astral.sh/uv/) | 0.11 | the AI service (uv also installs Python) |
| [Node.js](https://nodejs.org) | 22.22 or newer | the slides and the Firebase tests |
| Java | 21 or newer | the Firebase tests |

You only need the tools of the parts you want to run.

## 2. The app

**Android:** in Android Studio, open SDK Manager → SDK Tools → Show Package Details, then tick **CMake 3.22.1** and **NDK 28.2.13676358**.

**iPhone:** run `brew install cmake`. The CMake inside Android Studio is not used for iPhone builds.

```bash
git clone https://github.com/Ray-Man05/mobile-minip.git
cd mobile-minip/mobile/app
flutter pub get
flutter run
```

- The first build is slow because it downloads and compiles OpenCV. For iPhone, it also downloads the Firebase libraries (about 500 MB). The next builds are quick.
- The two face models are already in `assets/models`.
- For a real iPhone, first choose your team in Xcode, under Signing & Capabilities. We tested the face scan on an Android phone, not yet on an iPhone.
- The app opens on the team's real database. Ask the team for an account, or use your own project (part 5).

**No CMake?** Add `skip_build: true` under `dartcv4:` in `pubspec.yaml`. Everything works except the face scan. Don't commit that line.

## 3. The AI service

It runs on a computer connected to the same Wi-Fi as the phone. Face scan and voice roll call need it.

```bash
cd ai-service
uv run --no-group face uvicorn app.main:app --host 0.0.0.0 --port 8000
```

1. Find the computer's address: `ipconfig getifaddr en0` on a Mac, `hostname -I` on Linux, `ipconfig` on Windows.
2. In the app, open **Paramètres → Serveur IA** and type that address. The app forgets it when it restarts.
3. If the app can't connect, open `http://<address>:8000/health` on the phone. No answer means a firewall or a different network.

The first voice roll call downloads the Whisper `small` model (about 460 MB). For a lighter one, put `AI_VOICE_MODEL=base` before the command.

`--no-group face` skips `dlib`, an old face library that is slow to compile and that the app no longer uses.

## 4. The tests

From the root of the repository:

```bash
(cd mobile/app && flutter test)
(cd ai-service && uv run --no-group face pytest -m "not slow")
(cd firebase && npm ci && npm test)
```

The Firebase tests use a local emulator and never touch the real database.

## 5. Your own Firebase project

Use your own project for experiments. [FIREBASE_SETUP.md](FIREBASE_SETUP.md) explains how, step by step, in French (30 to 45 minutes). This command then creates the demo accounts and data:

```bash
DEMO_PASSWORD='choose-one' node firebase/seed.mjs path/to/service-account.json
```

> [!WARNING]
> Don't run it with the team's key: it overwrites data in the real database.

To give someone access to the Firebase console, see [docs/SETUP_ET_IAM.md](docs/SETUP_ET_IAM.md) (French).

## 6. The slides

```bash
cd presentation
npm install
npm run dev
```

`npm install` also downloads Chromium if you don't have it (about 600 MB). Only `npm run export`, which makes the PDF, uses it.

## 7. Free the space again

| What | Size | Delete it with | It comes back with |
|---|---|---|---|
| App build files | 3.3 GB | `flutter clean` in `mobile/app` | `flutter run` |
| Android NDK | 2.8 GB | untick it in Android Studio's SDK Manager | tick it again |
| Xcode build files | 1 GB | delete the `Runner-…` folder in `~/Library/Developer/Xcode/DerivedData` | the next iPhone build |
| Slides packages | 0.6 GB | `rm -rf presentation/node_modules` | `npm install` |
| AI service packages | 0.4 GB | `rm -rf ai-service/.venv` | the command in part 3 |

The passwords and the Firebase service account key are not in the repository, so keep your own copy.

Registered faces exist only on the computer that runs the AI service, in `ai-service/data`. If you delete that folder, students register again in the app.
