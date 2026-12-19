# Beyond Word

An anonymous confession app for university students, built with Flutter and Firebase.
Students can share what they can't say out loud, and admins keep the space safe by
reviewing every post before it goes public.

Final year project, Bachelor of IT (Hons), IIUM. **Grade A**, presented at the FYP showcase.

## Features

**For students**
- Sign up and log in with email and password, or with Google
- Post a confession anonymously, with an optional image
- Like, save and comment on confessions
- Search by keyword, and sort the feed by likes or by date
- Report a confession (self-harm, violence or hate, or a personal attack)
- Profile page with your own and your saved confessions

**For admins**
- Review new confessions: approve or reject them before they appear (only approved posts are shown or searchable)
- Handle reports: blur or delete a reported post, and mark reports as solved
- Give admin rights to other users

## Built with

| Part | Technology |
|---|---|
| App | Flutter (Dart), Provider for state |
| Sign-in | Firebase Authentication (email/password and Google) |
| Data | Cloud Firestore: `users`, `posts`, `reports` |
| Images | Firebase Storage |

## Team

Beyond Word was created by a team of two:

- **PARTNER_NAME**: co-creator of the idea; PARTNER_PART
- **Hadwan Hisham**: co-creator of the idea; backend (Firebase Auth, Firestore, Storage), UI and database design

This repository is a clean re-publish of our final year project code, prepared by Hadwan.
Firebase keys and project settings were removed, so you connect it to your own Firebase project to run it.

## Run it yourself

1. Install [Flutter](https://docs.flutter.dev/get-started/install) and the [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup).
2. Create your own Firebase project and turn on Authentication (Email/Password and Google), Firestore and Storage.
3. Connect the app to it. This creates the config files, which are kept out of git:
   ```
   flutterfire configure --out=lib/utils/firebase_options.dart
   ```
4. `flutter pub get`, then `flutter run`
5. To use the admin screens, set `isAdmin: true` on your user's document in the Firestore `users` collection. After that, admins can grant admin rights to others from inside the app.

## Project structure

```
lib/
  models/     user, post, report, admin
  services/   auth_service (sign-in), post_service (posts, likes, comments, moderation)
  screens/    users/ (home, search, create post, profile) and admin/ (reviews, reports, permissions)
  widgets/    post card, comments, like, save, report, filter, search
```
