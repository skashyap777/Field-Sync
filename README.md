# FieldSync

An offline-first field-agent visit logger built with Flutter. Log shop visits
with zero signal. Visits save on the device immediately, and a simulated sync
service demonstrates uploads and retries.

Built as a take-home for ID8NXT’s “Works without signal” brief.

## Screenshots

| Today’s visits and sync statuses | Log a visit |
| --- | --- |
| <img src="docs/screenshots/visits.png" alt="Visits dashboard with a date filter, daily totals, and Pending, Synced, Failed, and Syncing statuses" width="320"> | <img src="docs/screenshots/log-visit.png" alt="Visit form with shop name, date and time, outcome, and optional note" width="320"> |

Screenshots use sample visits.

## Features

- Today’s visits by default, with a date filter for other days. The list shows
  visits newest first and updates sync statuses live.
- Log the shop name, visit date and time, outcome, and an optional note.
  Outcomes are Visited, Order placed, Closed, No stock, and Follow-up.
- Save directly to SQLite and return to the list while sync runs separately.
  Saved visits survive app restart.
- Upload pending and failed visits through a fake API with about a 30% failure
  rate. Failed visits show their retry count.
- Trigger sync at app launch, after saving, with pull-to-refresh, or by tapping
  **Sync now**.
- Gradient dashboard with live totals, animated status pills, staggered list
  animations, and bundled Plus Jakarta Sans typography.

## How to run

Tested with Flutter 3.41.1 and Dart 3.11.0 on Android. Start an Android emulator
or connect an Android device, then run from the project root.

```sh
flutter pub get
flutter run
```

Run the widget tests for date filtering, saving, and sync retries.

```sh
flutter test
```

To try offline logging, turn on airplane mode, save a visit, then close and
reopen the app to see the saved record. The fake API simulates uploads in both
airplane mode and connected mode. If a visit shows **Failed**, tap **Sync now**
to retry it.

## How offline + sync works

Saving writes the visit to SQLite with `sync_status = pending` before returning
to the list. `SyncService` then picks up pending and failed visits, marks each
one as syncing, and calls `FakeSyncApi`. The fake upload takes one second. Each
attempt either marks the visit synced or marks it failed and increments its
retry count. Failed visits stay queued for the next sync run. On launch, the
service returns any interrupted uploads to pending.

Provider notifies the UI when statuses change, so the pills and daily totals
update as the queue runs.

## Tech

- **Flutter and Dart** for the app, **Provider** for state, and **sqflite** for
  local storage.
- **path** for the database location, **uuid** for visit IDs, and
  **google_fonts** for Plus Jakarta Sans.
- App code lives in `lib/models`, `lib/db`, `lib/services`, `lib/screens`,
  `lib/theme`, and `lib/widgets`.

## What I’d do next

- Integrate a real API with authentication and server-side IDs.
- Add connectivity-aware background sync with WorkManager and exponential
  backoff.
- Handle conflicts when users edit visits offline.
- Add shop-front photo capture with a separate upload queue.
- Add SQLite integration tests and expand coverage of sync edge cases.
