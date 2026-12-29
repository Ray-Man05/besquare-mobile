<p align="center">
  <img src="docs/images/hero.webp" width="100%" alt="BeSquare: the app suggests, the teacher decides. Three iPhones show a student's attendance rate, the teacher's home screen and an open session in dark mode.">
</p>

<p align="center">
  <b>BeSquare takes attendance in class, from a phone.</b><br>
  It recognises faces, listens to the roll call, and saves nothing until the teacher approves.
</p>

<p align="center">
  <a href="#see-it-work">See it work</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="SETUP.md">Install it</a> ·
  <a href="presentation">Slides</a> ·
  <a href="#license">License</a>
</p>

<p align="center">
  <a href="https://github.com/Ray-Man05/mobile-minip/actions/workflows/mobile.yml"><img src="https://github.com/Ray-Man05/mobile-minip/actions/workflows/mobile.yml/badge.svg?branch=main" alt="App tests"></a>
  <a href="https://github.com/Ray-Man05/mobile-minip/actions/workflows/ai-service.yml"><img src="https://github.com/Ray-Man05/mobile-minip/actions/workflows/ai-service.yml/badge.svg?branch=main" alt="AI service tests"></a>
  <a href="https://github.com/Ray-Man05/mobile-minip/actions/workflows/firebase.yml"><img src="https://github.com/Ray-Man05/mobile-minip/actions/workflows/firebase.yml/badge.svg?branch=main" alt="Firebase tests"></a>
</p>

## Why we built it

Calling 40 names at five seconds each takes over three minutes. Across the 24 sessions of a semester, that adds up to 1 h 20 of lost class. And a wrong mark on paper can go unnoticed for weeks.

BeSquare makes the roll call faster, records who was late, and lets students contest a mistake.

## See it work

<p align="center">
  <img src="docs/images/demo.webp" width="100%" alt="Animation of three iPhones: the teacher corrects a student's attendance, a student contests an absence, and the teacher accepts the claim.">
</p>

<p align="center"><i>The real app, filmed on an iPhone simulator with a demo class.</i></p>

## One app, three spaces

| Teacher | Student | Admin |
|:---:|:---:|:---:|
| <img src="docs/images/prof_home.webp" width="250" alt="Teacher's home screen with the current session"> | <img src="docs/images/eleve_walid.webp" width="250" alt="Student's home screen with their attendance rate and history"> | <img src="docs/images/admin_home.webp" width="250" alt="Admin dashboard with users, classes and overall attendance"> |
| Takes attendance,<br>answers claims and<br>exports the report as a PDF. | Follows their attendance,<br>contests an absence and decides<br>if their face can be used. | Manages the accounts<br>and the classes, and sees<br>the overall figures. |

## Four ways to take attendance

- **Face.** The teacher films the room, or takes photos on an iPhone. The app suggests who is there.
- **Voice.** The teacher calls the names and the students answer. The app ticks the ones it heard.
- **QR code.** One code per session. The scan by the student's phone is still simulated.
- **By hand.** Present, absent, late or excused, in two taps. This always works.

| Session | Voice roll call | Claims | Dark mode |
|:---:|:---:|:---:|:---:|
| <img src="docs/images/seance.webp" width="190" alt="An open session with its attendance rate and student list"> | <img src="docs/images/voix.webp" width="190" alt="The voice roll call panel with the class list"> | <img src="docs/images/reclamations_prof.webp" width="190" alt="Two student claims waiting for the teacher's answer"> | <img src="docs/images/dark_seance.webp" width="190" alt="The same session in dark mode"> |

## How it works

```mermaid
flowchart LR
  cloud["<b>Firebase</b><br>accounts, attendance,<br>claims"]
  subgraph room["In the classroom, on the same Wi-Fi"]
    phone["<b>Phone</b><br>finds the faces"]
    pc["<b>PC</b><br>compares faces,<br>writes down speech"]
  end
  cloud <-- "what the teacher<br>approved" --> phone
  phone -- "128 numbers per face,<br>or the sound" --> pc
  pc -- "suggestions" --> phone
```

1. **The phone finds the faces** and turns each one into 128 numbers. No photo or video leaves it.
2. **The PC compares those numbers** with the students who gave their consent. For the voice roll call, it turns the sound into text and does not keep the recording.
3. **The teacher checks and approves.** Only then is the attendance saved, and students see it right away.

## What is inside

| Folder | Content | Built with |
|---|---|---|
| [`mobile/app`](mobile/app) | The app, for Android and iPhone | Flutter, Provider, OpenCV |
| [`ai-service`](ai-service) | Face matching and speech to text, on the PC | FastAPI, Whisper, SQLite |
| [`firebase`](firebase) | Access rules, demo data, migration script | Firebase Auth, Firestore |
| [`presentation`](presentation) | The slides of our defence, in French | Slidev |
| [`docs`](docs), [`reports`](reports) | [Specification](docs/cahier_des_charges.md), research and design notes, mostly in French | |

301 automated tests run on GitHub: 125 for the app, 111 for the AI service and 65 for Firebase.

## Run it

```bash
cd mobile/app
flutter pub get
flutter run
```

[SETUP.md](SETUP.md) has the rest: tools to install, the AI service, the tests, the slides and your own Firebase project.

## Good to know

- This is a student project, not a finished product.
- Face scan and voice roll call need a PC on the same Wi-Fi. The other two ways don't.
- The face scan was tested on an Android phone, not yet on an iPhone.
- For now, any teacher can read every attendance record, not only those of their own sessions.
- In Morocco, using face recognition for real requires an authorisation from the CNDP, the data protection authority. This project doesn't have one.

## Team

Rayane Jaouhari · Mohamed Aniss Hach · Walid Idrissi Labkhati · Mafuleti Luwi · Salmane Elouzi

IRISI, Faculty of Sciences and Techniques of Marrakech, Cadi Ayyad University, 2026–2027

## License

[PolyForm Noncommercial 1.0.0](LICENSE.md). You can use, change and share this project for study, research, teaching or personal use. Commercial use needs our permission.

The fonts, AI models, logos and course documents in this repository belong to their owners and keep their own licenses.
