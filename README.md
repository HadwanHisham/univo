# Univo

**Your campus, anonymously.** Univo is an anonymous community app for IIUM students, built with
Flutter and Firebase. You can post a confession, ask a question, share campus news or a cat photo,
and help each other with answers. Everyone sees a random nickname such as *Curious Otter 31*, never
your name or email.

A student project, not an official IIUM app.

| Feed | Q&A thread | New post | Moderation | Dark mode |
|---|---|---|---|---|
| ![Feed](docs/screenshots/feed.png) | ![Q&A thread with a best answer](docs/screenshots/thread.png) | ![New post](docs/screenshots/compose.png) | ![Moderation](docs/screenshots/moderation.png) | ![Feed in dark mode](docs/screenshots/feed_dark.png) |

## Where it came from

Univo is the next version of **Beyond Word**, our final year project for the Bachelor of IT (Hons)
at IIUM (**Grade A**, presented at the FYP showcase). Beyond Word was an anonymous confession app
meant to replace the Telegram confession channels students used. Univo keeps that idea and widens
it into a Threads-style community: any topic, questions with answers, and moderation built in.

Beyond Word was created by a team of two:

- **Together:** the idea, the requirements, research with students, and the final presentation
  and demo.
- **Muhammad Danial bin Mohd Zahri:** system design (architecture, use case, flowchart and ERD),
  admin moderation, testing and bug fixing, and the FYP report.
- **Hadwan Hisham:** UI/UX design, database design, the app screens in Flutter, sign-in with
  Firebase Authentication, and posting and the feed in Firestore.

Univo's rebuild (new design, code and security rules) is by Hadwan.

## Features

- **Topics:** Confession, Q&A, Campus news, Cats & life, Lost & found, Events and Food. You can
  filter the feed by topic and by kulliyyah or mahallah, and sort it by latest, **hot this week**
  (the liveliest posts of the last 7 days) or most liked, all in one tap.
- **IIUM places:** tag a post with a kulliyyah (KICT, KENMS, AIKOL…) or a mahallah, then tap the
  tag or browse from Search to see everything about that place.
- **Polls:** add 2 to 4 options to a post. Votes are anonymous: everyone sees the totals, and only
  you can see what you picked.
- **Replies to replies:** answer a specific reply. It sits under it with an *@nickname*, one level
  deep so threads stay easy to read.
- **Activity:** a bell shows "Kind Panda 18 replied to your post", "… picked your answer as the
  best" and "… and 4 others liked your post", with a count of new items. In-app only, so no paid
  plan or server code is needed.
- **Q&A:** replies on a question are answers. The asker can mark one as the **best answer**; it is
  pinned to the top and the question shows *Answered*.
- **Anonymous by design:** each account gets a random nickname with an animal avatar. Other users
  can't see emails, real names or account ids.
- **Photos without a paid plan:** photos are shrunk on the phone (max 1080 px) and stored inside
  the post in Firestore, so Firebase Storage and the Blaze plan aren't needed.
- **Safety:** posts with a photo wait for a moderator. Anyone can report a post with a reason.
  Moderators approve or reject photo posts, keep or hide reported posts, and add other moderators
  by nickname.
- **Motion:** an opening animation that draws the logo, a like burst with rolling counts,
  double-tap to like, shimmer placeholders while loading and smooth screen transitions. All of
  it switches off when the phone's *Remove animations* setting is on.
- **Also:** pull down to refresh any list, likes, saved posts, search as you type, light and dark mode (follows the phone, or pick one under Profile → ☰ → Appearance), and
  sign-in with email or Google.

## How anonymity works

| Collection | Who can read it | What it holds |
|---|---|---|
| `profiles/{uid}` | Signed-in users | The nickname only |
| `users/{uid}` | The owner and moderators | Moderator flag and saved posts. No email is stored |
| `posts`, `posts/{id}/replies` | Signed-in users (approved posts only) | Nickname, topic, text, optional photo, place tag, poll totals, likes |
| `posts/{id}/votes/{uid}` | The voter only | Which poll option you picked |
| `users/{uid}/activity` | The owner only | Your Activity notes (who replied, liked or picked your answer) |
| `reports` | Moderators | Post id, reason, status |

The email lives only in Firebase Authentication. [`firestore.rules`](firestore.rules) enforces this
on the server, so a modified app can't get around it. For example:

- A post's nickname must match the author's own profile, and a nickname has to be built from the
  app's own word lists.
- Text posts go live at once, but posts with a photo must start as *pending*.
- A like only adds or removes your own id. Reply counts change by exactly one, together with the
  reply itself.
- Only the asker can choose the best answer, and it must be a reply that exists.
- A poll vote is one per person and final, and it raises exactly one option by one, written
  together with your private vote.
- A reply to a reply must name the real author of the reply it answers.
- There is no server code, so the person who acts writes the Activity note. The rules check that
  the reply, like or best answer it describes really exists and was made by the writer, so nobody
  can fake one.
- Users can't make themselves moderators, and only moderators can change a post's status or read
  reports.

[`tool/rules_check.py`](tool/rules_check.py) tests the rules with 104 allowed and denied cases
against the local emulators.

## Built with

| Part | Technology |
|---|---|
| App | Flutter 3 (Dart 3), Material 3, Provider |
| Sign-in | Firebase Authentication (email and password, Google) |
| Data | Cloud Firestore with security rules and composite indexes |
| Tests | `flutter test` (unit and widget tests) and a rules test against the Firebase emulators |

## Project structure

```
lib/
  main.dart            starts Firebase (and the local emulators when asked)
  app.dart             sign-in gate; sets up the session (nickname, moderator flag, saved posts)
  core/                theme and colours, topics, nickname words, time labels, photo handling
  data/models/         Post, Reply, Report, Session
  data/repositories/   auth, users, posts and replies, moderation: all Firestore access lives here
  ui/                  screens by feature: intro, auth, home, post, search, profile, moderation,
                       and shared widgets (icons, motion, post tiles)
firestore.rules        server-side security rules
firestore.indexes.json composite indexes for the feed, topics, profile and search
tool/                  rules_check.py, seed_demo.py, generate_icons.dart
test/                  unit and widget tests
```

## Run it yourself

You need [Flutter](https://docs.flutter.dev/get-started/install), the
[Firebase CLI](https://firebase.google.com/docs/cli) and the
[FlutterFire CLI](https://firebase.google.com/docs/flutter/setup), plus Java 25 or newer for the
Firebase emulators.

1. Create a Firebase project and turn on Authentication (Email/Password and Google) and Firestore.
   For Google sign-in on Android, add your debug SHA-1 fingerprint to the Firebase Android app.
2. Connect the app. This creates the config files, which are kept out of git:
   ```
   flutterfire configure --out=lib/firebase_options.dart
   ```
3. Add the Firestore and emulator settings to the `firebase.json` that step 2 created:
   ```json
   "firestore": { "rules": "firestore.rules", "indexes": "firestore.indexes.json" },
   "emulators": {
     "auth": { "port": 9099, "host": "0.0.0.0" },
     "firestore": { "port": 8080, "host": "0.0.0.0" },
     "ui": { "enabled": false },
     "singleProjectMode": true
   }
   ```

### Try it on your computer (no real data)

```
firebase emulators:start --only auth,firestore
python tool/seed_demo.py
flutter run --dart-define=USE_EMULATORS=true
```

The seed script fills the local emulators with demo posts. Sign in with `demo@univo.test` /
`univo-demo`. That account is a moderator, so you can try every screen. On the Android emulator the
app reaches your computer at `10.0.2.2`; on a real phone, add `--dart-define=EMULATOR_HOST=<your PC's IP>`.

### Use your real Firebase project

```
firebase deploy --only firestore:rules,firestore:indexes
flutter run
```

To make the first moderator, set `isAdmin: true` on your own document in the `users` collection in
the Firebase console. After that, moderators can add others from the Team tab.

### Install on an Android phone

```
flutter build apk --release --split-per-abi
```

Copy `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` to your phone (most phones from
the last several years; `app-armeabi-v7a-release.apk` is for older ones), open it and allow
installing from that app. A local `apk/` folder for these copies is ignored by git.

## Checks

```
flutter analyze
flutter test
python tool/rules_check.py      # emulators must be running; wipes emulator data first
```

To change the logo, edit `lib/ui/widgets/univo_logo.dart`, then run
`flutter test tool/generate_icons.dart` and `dart run flutter_launcher_icons`.
