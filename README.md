# SmartTask

A Flutter task manager starter app for planning your day, tracking tasks, and
seeing your progress.

## Run locally

```sh
flutter pub get
flutter run
```

The project is scaffolded for Android, iOS, and web. It starts with an empty
task list. Tasks, earned points, and unlocked themes are kept in memory and
reset when the app restarts.

SmartTask asks for a name and email to create a local device profile and
remembers it between launches. This is not a secure online account: it has no
password, email verification, or cloud sync. Signing out removes the saved
profile from the device.

## Starter features

- Local user profile with sign-in and sign-out
- Daily overview with task completion progress
- Task list with all, today, upcoming, and completed filters
- Add tasks with a category and due date
- Stats board for total, completed, open, and upcoming tasks
- Earn 10 points when completing a task for the first time
- Spend points to unlock and apply color themes in the store
