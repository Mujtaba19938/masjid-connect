# Masjid Connect

A community app that keeps worshippers connected to their mosque: Jama'ah
times, gatherings and events, announcements, and fundraising campaigns.
Built with Flutter (Android, iOS, web) and Supabase.

![Screens](screenshots/all_screens.png)

## Features

- **Prayer times**: adhan times calculated on the device for each mosque's
  location and time zone, plus Jama'ah times set by the mosque (fixed, or
  minutes after adhan). Jumu'ah on Fridays. Reminder toggle per prayer.
- **Mosques**: search, follow, mosque profile with times, events, posts,
  campaigns and contact details, and a "Live" badge.
- **Events**: weekly, monthly or one-off gatherings, with Going, Interested
  and Volunteer RSVPs.
- **Feed**: featured cards (seasonal, e.g. Ramadan), photo posts and
  announcements.
- **Campaigns**: goal and progress. Donate opens the mosque's own payment page
  or bank details; the app never handles payments.
- **Ramadan**: "Do you fast today?" tracker, shown only during Ramadan.
- **Admin mode**: mosque admins manage times, events, posts, announcements and
  campaigns. New mosques wait for platform approval.
- **In-app updates**: see below.

## Project layout

```
lib/
  core/        config, theme, shared widgets, formatting
  data/        models, Supabase repository, Riverpod providers
  services/    prayer time calculation, update checks
  routing/     GoRouter routes
  features/    one folder per screen area
supabase/
  migrations/  database schema and row-level security
  seed.sql     sample (fictional) mosques
```

## Running

```
flutter pub get
flutter run
```

The Supabase URL and publishable key are in `lib/core/config.dart`. They are
safe to ship: access is enforced by row-level security.

## Releasing an update

Installed apps check this repository's latest GitHub Release. The check runs
3 seconds after launch, every 6 hours after that, and from **Profile &
Settings → App updates**. On Android the app downloads the attached APK and
opens the installer. On iOS and web it opens the release page.

1. Bump `version:` in `pubspec.yaml`, e.g. `1.1.0+2`, and commit.
2. Tag and push (`git tag v1.1.0 && git push origin v1.1.0`), or open **Actions → Release → Run workflow**, which tags the pubspec version itself.
3. The `Release` workflow builds a signed APK and publishes the release.

The repository must be public so the app can read its releases without
logging in.

The workflow needs these repository secrets. Every update must be signed with
the same key, or Android won't install it over the old version.

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key password |

## Tests

```
flutter test
```
