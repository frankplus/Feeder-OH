# Feeder for OpenHarmony

A port of [Feeder](https://github.com/spacecowboy/Feeder), Jonas Kalderstam's free and open-source RSS, Atom and JSON Feed reader for Android, to OpenHarmony and Oniro. It is written in ArkTS with ArkUI and runs on API 23. Like the original it needs no account and no backend: feeds are fetched and stored on the device.

| Android original | This port |
|---|---|
| <img src="screenshots/android-original.jpg" width="270" alt="Feeder on Android"> | <img src="screenshots/port.jpg" width="270" alt="The port on an Oniro phone"> |

The original is shown with its own news feed and the port with the test feeds it was checked against, so the articles differ.

<img src="screenshots/drawer.jpg" width="200" alt="The feeds and tags in the drawer"> <img src="screenshots/reader.jpg" width="200" alt="Reading an article"> <img src="screenshots/menu.jpg" width="200" alt="The list's menu"> <img src="screenshots/settings-dark.jpg" width="200" alt="Settings in dark mode">

## What it does

The port follows Feeder 2.26.0:

- RSS, Atom and JSON Feed, parsed as the original parses them, including feeds served with no or an unknown content type;
- the drawer with all feeds, saved articles, tags and unread counts;
- adding a feed by its URL, with the original's search result list and its errors for a URL that is not a feed;
- editing and deleting feeds, with the per-feed options (notify, thumbnails, extra unique IDs, open articles with) and block or allow rules;
- the article list as cards, with its display options, read and unread, mark all as read, swipe to mark as read, and sorting;
- the reader, rendering the article's HTML (text, images, links, lists, block quotes), with save, mark as unread, reading time, share and open in the browser;
- saved articles (bookmarks), kept across syncs;
- reading offline: articles stay on the device after a sync;
- OPML import and export, checked both ways against the original;
- sync on pull-to-refresh and in the background on a schedule (every hour by default, only on Wi-Fi or while charging if you ask), with notifications for new articles per feed;
- the Settings screen with its groups (theme, block list, text settings, syncing, article list, reader), and the themes System, Day, Night and E Ink.

The unit tests cover the feed parsers on fixed RSS, Atom and JSON feeds, OPML reading and writing, the block list, reading time and the settings.

## What differs from the original

Left out because they were outside the port's scope:

- cross-device sync (Feeder Sync);
- the OpenAI summaries and translation, and on-device translation;
- reading articles aloud;
- the home-screen widget;
- fetching the full text of an article (the original's readability extraction).

Different on OpenHarmony:

- OPML import reads a file from a URL instead of the system file picker, and export writes `feeder-export.opml` to the app's own storage instead of asking where to save it;
- Dynamic colours and the Black or Dark choice for the dark theme are kept as settings but do not repaint the app: OpenHarmony has no wallpaper-derived palette;
- the background sync repeats at most every 20 minutes, the shortest period OpenHarmony's work scheduler allows ("Every 15 minutes" becomes 20);
- adding a font from a file is not offered: the reader's fonts are Roboto and the system's;
- the original adds its own "Feeder News" feed on first start; the port starts with no feed;
- the battery optimisation row is left out: it opens an Android system setting;
- the translations: the port is in English.

## Build and install

You need the OpenHarmony SDK (API 23), the OpenHarmony command-line tools, and the [`oniro-app`](https://www.npmjs.com/package/@oniroproject/oniro-app) CLI.

```sh
oniro-app build          # builds a signed HAP under entry/build/default/outputs/default/
oniro-app app install    # installs it on the connected device or emulator
oniro-app app launch
```

The repository carries no signing material. Before the first build, run `oniro-app sign --bootstrap` to generate development keys; it fills `signingConfigs` in `build-profile.json5` and writes the keys to `signatures/` (git-ignored). Keep that local change to `build-profile.json5` out of commits.

The unit tests are under `entry/src/ohosTest`.

## Releasing

Releases go to the [Oniro App Store](https://store.iparo.app) from GitHub Actions ([`.github/workflows/oniro-store.yml`](.github/workflows/oniro-store.yml)). The shared [`oniro-app-store-actions`](https://github.com/eclipse-oniro4openharmony/oniro-app-store-actions) workflow builds the HAP from the tagged commit, attaches it to a GitHub release and registers it with the store, which marks it *Built from source*. No secrets are stored in the repository.

1. Raise `versionCode` (and `versionName`) in `AppScope/app.json5`; the store accepts only a higher `versionCode` than the last published one.
2. Commit and push to `main`.
3. Tag and push: `git tag v1.0.1 && git push origin v1.0.1`.

CI signs with the SDK's development key. The first release creates the store listing, owned by the GitHub account that pushed the tag, which must have signed in to the store once.

## How it was made

The port was produced by an automated app factory, in runs of its port loop: it reads the Android source and records the app on an emulator, writes a specification (`.factory/appspec.json`), has coding agents implement it slice by slice, and checks the result on a device against the original's recorded behaviour and screenshots. The commit history is the factory's own, with commits after verifications on the device passed; [`docs/run-report.md`](docs/run-report.md) is the run's record. No code was written by hand.

## Licence and credits

Feeder is by [Jonas Kalderstam](https://github.com/spacecowboy) and its contributors, licensed under the GNU General Public License v3.0. This port is a derivative work under the same licence; see [LICENSE](LICENSE).
