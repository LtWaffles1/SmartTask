# SmartTask

A Flutter task manager starter app for planning your day, tracking tasks, and
seeing your progress.

## Run locally

```sh
flutter pub get
flutter run
```

The Android launcher icon is generated from `icon.ico`. After changing that
file, regenerate the Android icon images with:

```sh
dart run flutter_launcher_icons
```

The project is scaffolded for Android, iOS, and web. It starts with an empty
task list. Tasks, earned points, unlocked themes, and the active theme are saved
locally on the device for the profile that created them.
Toggle dark or light appearance from the account menu; the choice is saved with
that profile, and the selected store theme colors the background and accents in
either mode.

SmartTask asks for a name and email to create a local device profile and
remembers and reopens the active account between launches. Use **Switch
account** to choose a saved profile or add another one; switching accounts
keeps each profile's tasks and theme progress on the device. These local
profiles are not password-protected and do not sync across devices.

## Starter features

- Local user profile with sign-in and sign-out
- Daily overview with task completion progress
- Task list with all, today, upcoming, and completed filters
- Add tasks with a category and due date
- Stats board for total, completed, open, and upcoming tasks
- Earn 10 points when completing a task for the first time
- Spend points to unlock and apply color themes in the store
