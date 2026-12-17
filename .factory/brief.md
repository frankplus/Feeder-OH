# feeder-OH — standing notes

Port of **Feeder** 2.26.0 (spacecowboy/Feeder) to OpenHarmony, bundle `com.oniro.factory.feeder`.
The release the port is made from: git tag `2.26.0`, commit `ecaad4a`, F-Droid build
`app-fdroid-release.apk`, package `com.nononsenseapps.feeder`.

**Slices 1 (core reading), 2 (feeds & OPML) and 3 (saved & reading comfort) are built and verified.**
`factory verify --device GS6EVCTU800927` last passed 2026-12-17 (nothing failed: 51/51 flows — 43 F-points and 8
route walks, 20/20 unit tests, Q 0.930). Slices 4–5 are the next sessions'.

## Where things live
- **Original checkout** (read-only, never change): `/home/francesco/Desktop/oniro/factory-apps/feeder/src/feeder`.
  Its `AGENTS.md` has the architecture (MVVM, Kodein DI, Room DB v40, package map).
- **APK** (recording): `/home/francesco/Desktop/oniro/factory-apps/feeder/apk/app-fdroid-release.apk`.
- **Test data** (shared by both sides, fixed): `/home/francesco/Desktop/oniro/factory-apps/feeder/testdata`.
- **Android emulator** (recording): AVD `factory-android`, `emulator-5554`. Start headless:
  `~/Android/Sdk/emulator/emulator -avd factory-android -read-only -no-window -no-audio -no-boot-anim -no-snapshot-save -gpu swiftshader_indirect`
- **OpenHarmony phone** (verification): `GS6EVCTU800927` — model `Plinius`, API **26**. Other hdc targets are
  not this port's. Oniro emulator lanes: `oniro-app emulator start --instance <n>`.

## Test data and how to reach it
Serve it from the host (a background task):
`python3 -m http.server 8765 -d /home/francesco/Desktop/oniro/factory-apps/feeder/testdata`

Every file uses the base `http://localhost:8765`, so the feeds are byte-identical on both sides.
- Emulator: `adb -s emulator-5554 reverse tcp:8765 tcp:8765`.
- Phone: `hdc -t GS6EVCTU800927 rport tcp:8765 tcp:8765` (already set; redo after an hdc restart). On the
  phone `curl`/`nc` do not exist; the app is the way to test the link.

| File | Format | Contents |
|---|---|---|
| `rss-news.xml` | RSS 2.0 | "Oniro Daily News", 4 items, HTML bodies (images, links, `<ul>`/`<ol>`, block quote), an audio enclosure |
| `rss-tech.xml` | RSS 2.0 | "Oniro Tech Blog", 3 items, `content:encoded`, an audio enclosure |
| `rss-photos.xml` | RSS 2.0 | "Oniro Photo Gallery", 2 items, image enclosures |
| `atom-blog.xml` | Atom 1.0 | "Oniro Atom Journal", 3 entries, feed+entry authors, categories, `content type="html"` |
| `jsonfeed-podcast.json` | JSON Feed 1.1 | "Oniro Podcast Notes", 2 items, authors, tags, attachments |
| `feeds.opml` | OPML 1.1 | the five feeds tagged News/Tech/Photos/Blogs, one uncategorised (for slice 2) |
| `index.html`, `not-a-feed.html` | HTML | **invalid input**: an HTML page is not a feed |
| `images/*.png` | PNG | flat images the bodies reference |
| `news/…/index.html`, `tech/…`, `atom/…`, `podcast/…`, `photos/…` | HTML | **added by slice 1**: a real page for
  each article link (e.g. `/atom/journal`), so the reader's "Open in Web view" no longer shows a 404 |

Dates are fixed in Sep/Oct 2026. `testdata/README.md` has the same table (without the added pages).

## The plan (committed)
`factory scope`: **23 rows — 17 in scope across 5 slices, 6 later**. Slices:
1. **Core reading — DONE, verified**: `feed-list`, `add-feed`, `article-list`, `reader`, `sync`, `offline-reading`.
2. **Feeds & OPML — DONE, verified**: `manage-feed` (edit/delete, per-feed options), `opml` (import & export,
   round-tripped with the original: `.factory/opml-roundtrip/`).
3. **Saved & reading comfort** (next): `bookmarks`, `list-display`, `text-settings`, `reader-options`.
3. **Saved & reading comfort**: `bookmarks`, `list-display`, `text-settings`, `reader-options`.
4. **Settings**: `appearance`, `sync-settings`, `sort-and-limits`, `blocklist`.
5. **Notifications**: `notifications`.

Later (out of the port for now): `feeder-sync`, `ai-summaries`, `local-translation`, `read-aloud`, `widget`,
`full-text`. **Parts** that a later slice must name in `parts` or leave out: `opml` →
`doc:README.md#features/opml-import-export`; `appearance` → `doc:README.md#features/material-design`;
`notifications` → `doc:README.md#features/notification-support`; `offline-reading` →
`doc:README.md#features/offline-reading` (slice 1 named this one, in F14).

## What slice 1 built (all under `entry/src/main/ets/`)
- **Spec**: `.factory/appspec.json` — 4 screens (FeedList home, AddFeed, Reader, ArticleWeb), 4 routes,
  20 F-points, entities Feed/FeedItem/SearchResult, a `seed` that subscribes 3 of the test feeds through the
  UI, and a `stores` contract for `FeedStore`.
- **Data layer** (`model/`, written by the session):
  - `XmlDom.ets` — a small XML reader (the SDK's XmlPullParser gives attributes no name).
  - `FeedParser.ets` + `FeedText.ets` — RSS 2.0/RDF, Atom 1.0 and JSON Feed 1.1, typed `FeedError`s.
  - `Http.ets` (`@kit.NetworkKit`), `Format.ets` (dates), `FeedStore.ets` (RDB `Feeder.db`, tables `feeds`
    and `items`; read state survives a sync), `SyncScheduler.ets` + `entryability/SyncWorkAbility.ets`.
- **Screens** (`screens/`): `FeedListPage`, `AddFeedPage`, `ReaderPage`, `ArticleWebPage`; parts under
  `components/feedlist/`, `components/addfeed/`, `components/reader/`.
- **Strings**: `resources/base/element/string.json` holds every user text (verbatim from the original).
- **`module.json5` is the project's own** (not in `.factory/shell.json`): it carries the `SyncWorkAbility`
  WorkScheduler extension ability.
- **Unit tests**: `entry/src/ohosTest/ets/test/model/FeedParser.test.ets` + `FeedSamples.ets` (the test feeds
  inlined — the test HAP cannot read `rawfile/testdata/…`; read feeds from constants instead).

## What slice 2 built (all under `entry/src/main/ets/`, committed)
- **Spec**: 6 screens (added **EditFeed** and **OpmlImport**), 6 routes, 31 F-points (F21–F31 are slice 2's); the
  `Feed` entity grew `openArticlesWith`, `fetchOgImages`, `alternateId`, `blockRules`, `allowRules`; the store
  contract grew the methods below.
- **`model/Opml.ets`** — `writeOpml(feeds, settings, blocklist)` / `parseOpml(xml)` / `OpmlError`, a faithful port
  of `OpmlWriter.kt` + `OpmlPullParser.kt`: tag outlines wrap their feeds, an untagged feed is top-level, a feed
  is `<outline type="rss" xmlUrl title text>` plus `feeder:` attributes, settings and the blocklist under
  `<feeder:settings>`, attribute whitespace written `&#10;`/`&#9;`, and the original's
  reduce-to-url-and-type retry when a document is not well-formed. Pure text in, pure data out.
- **`screens/EditFeedPage.ets`** — URL / Title / Tag, per-feed options (fetch images, notify, extra unique IDs),
  what the article opens with, block and allow rules; OK saves, a URL that is not a URL is refused, Back leaves
  without saving. Reached from the drawer's overflow ("Edit feed") — with several feeds visible it first asks
  which (a picker, as the original does), with one it opens it directly.
- **`screens/OpmlImportPage.ets`** — an OPML URL, an Import action, then what the file holds
  ("Import N feeds with M tags?" and the feed titles/URLs) with OK to add and Cancel to go back; a file that is
  not OPML says "Failed to import OPML".
- **`FeedListPage`** — the overflow gained Edit feed, Delete feed (a tick list, with `delete_feed_ok`), Import
  feeds from OPML and Export feeds to OPML, in the original's order, plus the "Exported feeds to OPML" snackbar.
- **`FeedStore`** — `updateFeed`, `deleteFeed`, `exportOpml`, `exportOpmlToFile` (writes
  `files/feeder-export.opml`), `importOpml`, `fetchOpml`, and `addFeedColumns` (an ALTER TABLE migration that
  adds the five new feed columns to an existing `Feeder.db`).
- **Unit tests**: `ohosTest/ets/test/model/Opml.test.ets` — the shared `feeds.opml`, a document with every
  per-feed option plus settings and a blocklist (as the original writes it), a write→read round trip, tags
  grouping, a page that is not OPML, and a feed outline with no URL.
- **Round trip with the original, checked on the emulator**: `.factory/opml-roundtrip/` (both files and how).

## What slice 3 built (all under `entry/src/main/ets/`, committed)
- **Spec**: 8 screens (added **Settings** and **TextSettings**), 8 routes, **43 F-points**. Slice 3's: bookmarks
  F32/F33, list-display F34–F36, text-settings F37–F39/F43, reader-options F40–F42. F35/F39/F41/F42 are `given`
  the seed because they end on the article list (`article_list` is not there on empty data).
- **`model/SettingsStore.ets`** — the app's settings in one preferences file under the original's `PREF_*` keys
  (`archmodel/SettingsStore.kt`): the article-list, reader, text and image-loading settings, each with a setter
  that writes and flushes. `FeederSettings` has `copy()` and **`get()` returns a copy**. Slice 4 adds the theme,
  sync, sort/limits and blocklist keys to the same store. **`model/Prefs.ets`** holds the one cached
  `sharedPreferences` handle (FeedStore uses it too). **`model/ReadingTime.ets`** is the 220-words-a-minute
  estimate the list and the reader show.
- **`screens/SettingsPage.ets`** — the reading settings in the original's order and labels: a "Text" group with
  the Text-settings row, "Article list" (article style, max lines, show only title, swipe to mark as read, mark
  as read on scroll, thumbnails, estimated reading time, floating action button), "Reader" (open items by default
  with, open links with, in-app audio player, open adjacent, paging mode, justify article text) and "Image
  loading" (only on Wi-Fi). Each picker opens in a `BottomSheet`. Slice 4 adds the Theme/dynamic/dark, Sync and
  Block-list groups (and slice 5 a notification toggle) to this same screen.
- **`screens/TextSettingsPage.ets`** — font (Roboto / System default), a text-scale slider (1–2x, written on
  release), Bold/Italic preview toggles, and a preview in the original's scripts. The reader's body takes the text
  scale, font and justification.
- **`components/reader/ArticleAudio.ets`** — the in-app audio player chip (`AVPlayer`) for an item's audio
  enclosure, shown when the reader option asks for it.
- **`FeedListPage`** — the drawer's "Saved articles" (with a count) and the Saved filter, the Settings menu item,
  the list-display options applied to the cards (style, thumbnails with Wi-Fi-only, max lines, titles only,
  reading time, paging mode as a `Swiper`, the FAB on/off, mark read on scroll), and a bookmark mark on saved
  cards. **`ArticleCard`** carries them. **`ReaderPage`** — Save/Saved chip, Mark unread, previous/next article,
  the audio player and the "open links with" choice. **`ArticleWebPage`** loads a param that is already a URL
  (the link opener).
- **`FeedStore`** — `items.bookmarked` with `setBookmarked`/`listSavedItems`/`savedCount`; `listItems` gained
  `onlySaved`; `FeedStore.init` opens the settings store; both stores share `Prefs.sharedPreferences`.
- **Unit tests**: `ohosTest/ets/test/model/Settings.test.ets` — the reading-time format and settings written by
  one store read back by a fresh store.
- **Judge findings V10/V11/V12 fixed** (the "Text" section header, the TextSettings margins, the preview
  scroll/padding). **V9 (the search icon) stays** — asked Q3.

## What the next session does (slice 4: appearance, sync-settings, sort-and-limits, blocklist)
1. `factory scope brief --slice 4`, `factory spec guide`, `factory lessons`.
2. **appearance**: theme (System/Day/Night/E Ink), dynamic colour and preferred dark theme. The port's
   `theme/Theme.ets` is the factory's own; a theme override belongs there or in a new theme store that
   `SettingsStore` feeds. Note the app's look (`look.json`) is the original's; changing the theme is a runtime
   override, not a new look.
3. **sync-settings**: check-for-updates frequency, on startup, only on Wi-Fi, only when charging — the port has
   `SyncScheduler`; the settings feed it.
4. **sort-and-limits**: sort order and max items per feed (`FeedStore.listItems` order; sync pruning).
5. **blocklist**: filters + apply-to-summaries/links (the original's `Blocklist`, `PREF_BLOCKLIST*`). The OPML
   writer/parser already carry the blocklist, so keep it in step.
6. All four are groups on the **same `SettingsPage`** (`settings_list` already exists). The recorded state `s10`
   shows the whole original Settings screen, so slice 4 closes the 17 "not found" elements `factory review`
   lists there.
7. Each feature needs an F-point naming it; add the `parts` the scope lists (`appearance` must name
   `doc:README.md#features/material-design`). Verify with `--screens Settings` first, then the whole run.
8. Commit (signed off `Signed-off-by: Francesco Pham <francesco.pham1@h-partners.com>`, no agent trailers).

## The look
`factory look derive` → `.factory/look.json`: accent `#0B8043`; type.display 28, type.title 22, type.body 16,
type.secondary 12, space.l 16. The theme (`ets/theme/Theme.ets`) takes them. The last verify (slice 2):
dark 1.00, contrast 1.00. The vision judge is happy with the look; the only open judge finding is asked (Q3).
Slice 2's two new screens (EditFeed, OpmlImport) have **no recorded state** in `.factory/reference/model.json`,
so the judge has nothing to compare them with — they were judged only by the deterministic checks
(`labels` 0.45, the kit's `#nav_back`/`#open_drawer` accessibility text, the slice-1 finding that stays).

## Recording (`.factory/reference/model.json`, 44 states)
- The fresh traversal (s01–s42) ran from empty data; s10 is the notification-permission prompt.
- The developer then seeded `rss-news.xml`, `atom-blog.xml`, `jsonfeed-podcast.json` by hand and tagged one
  **News**; the `--follow` pass recorded the article list with cards (s43/s44), the drawer (s44/s45) and the
  reader (s46/s47).
- **No recorded state** for: the AddFeed result card, the OPML import/export screens, the edit-feed screen
  populated with a real feed. Build them from the code.
- s44/s45/s46 are Feeder News data (the app's own live changelog), so a `shows` comparison against them
  cannot match the Oniro test feeds; slice 1 named them in `source.states` but used no `shows`.
- The original adds its own **"Feeder News"** feed on first run. **The port does not** (Q2): its live
  articles would make the fixed-data flows unstable. Revisit if the developer answers Q2 differently.

## What I learned of this app (for whoever builds the rest)
- **Parsers are the contract.** `ParsedFeed` (`title, home_page_url, feed_url, description, icon, author,
  items`) and `ParsedArticle` (`id`=guid, `url`, `title, content_html, content_text, summary, image,
  date_published, date_modified, author, tags`=categories`, attachments`=enclosures`, hasFeedImage`) are
  ported and unit-tested on the test feeds. `hasFeedContentType()` accepts `text/*`, `*/json`, `*/xml`.
  Failures are typed: in the port, `FeedError.code` ∈ {InvalidUrl, NotHtml, UnsupportedContentType, HttpError,
  RSSParseError, NoAlternateFeeds, NoBody}.
- **OPML format** (`model/opml/OpmlWriter.kt` + `OpmlPullParser.kt`): `<opml version="1.1"
  xmlns:feeder="https://nononsenseapps.com/feeder">`, `<head><title>Feeder</title></head>`, `<body>`. Tags are
  nested `<outline title="Tag">` wrapping feed outlines; an uncategorised feed is top-level. A feed is
  `<outline type="rss" xmlUrl="…" title="…" />` with optional `feeder:` attrs (notify, imageUrl,
  fullTextByDefault, openArticlesWith, alternateId, fetchOgImages, blockRules, allowRules). Settings live in
  `<feeder:settings>`. An exported OPML must import into the original and the other way round.
- **Navigation destinations** (`ui/compose/navigation/NavigationDestinations.kt`): SearchFeed, TextSettings,
  AddFeed, EditFeed, Settings, Feed, Article, SyncScreen.
- **Settings** (`archmodel/SettingsStore.kt`, `PREF_*`): theme, darkTheme, dynamicTheme, feedItemStyle,
  showThumbnails, loadImageOnlyOnWifi, maxLines, listShowOnlyTitles, showReadingTime, swipeAsRead,
  markAsReadOnScroll, showFab, pagingMode, syncOnResume, syncOnlyOnWifi, syncOnlyOnCharging, syncFrequency,
  textScale, font, justifyText, maxItemCountPerFeed, defaultOpenItemWith, openLinksWith, openAdjacent,
  useInAppAudioPlayer, blocklistApplyToSummaries/Links. **Per-feed** (`Feed`): notify, tag, alternateId,
  fetchOgImages, fullTextByDefault, openArticlesWith, blockRules, allowRules.

## Factory and device notes learned in slice 1
- **List bottom padding is a fixed inset**: `.padding({ bottom: N })` shrinks the visible list (an empty band
  the size of N); use `.contentEndOffset(N)` for space at the end of the content instead. This was judge
  finding V8.
- **WorkScheduler**: `workScheduler.startWork` fails with `9700005` when a **persisted** work with the same
  id is already registered (which happens on every launch, and inside the job's own process calling
  `FeedStore.init`). List `workScheduler.obtainAllWorks()` first and skip registering if it is there; log
  "sync scheduled". A `workScheduler`-type extension ability must be declared in `module.json5`. The work
  fired ~6 s after registration on this device.
- **`@kit.ShareKit` does not exist** on OpenHarmony (HarmonyOS-only): share with
  `ohos.want.action.sendData` (text/plain, title+link), and copy the link to the clipboard when nothing takes
  it.
- **Web dark mode**: `.darkMode(WebDarkMode.Auto).forceDarkAccess(true)` on the `Web` component renders HTML
  in dark mode; `prefers-color-scheme`/`Canvas` CSS alone does not follow the app's forced mode.
- **The unit-test HAP cannot read `ohosTest/resources/rawfile/…`** through the app context: inline the feed
  bytes (as `FeedSamples.ets`) or the tests error in `beforeAll`.
- **Oniro emulator / phone**: the app takes a `factory_color_mode` want parameter for dark photos; the walk's
  "seeded" snapshot is kept on the device.
- The static test server must be running and the `hdc rport` set before every verify; the phone has internet,
  so a live feed would sync if the port subscribed one (it does not).

## Factory and device notes learned in slice 2
- **Touch nothing while `factory verify` runs.** Any `hdc` command of your own, or an Android emulator booting on
  the host, makes the walker flake: a `dumpLayout` times out, or the app is reported "not on screen (windows:
  com.ohos.sceneboard)" at step 0 and the whole run dies (G3 "home not reached"). Three verify attempts here
  were lost that way (and session 3 lost its seed that way, most likely to the emulator I had just started):
  the same flows pass in a clean run. Start the emulator only after a verify has finished.
- **A wedged `uitest` hangs later commands**: a leftover `uitest uiInput inputText` or `uitest dumpLayout` on the
  device makes the next one fail with "Wait for subscribe uitest.broadcast.command.reply timeout". Look with
  `hdc -t GS6EVCTU800927 shell "ps -ef | grep uitest"` and kill the stray process before blaming the app
  (`killall uitest` is not there; `kill -9 <pid>` works, and the process often exits on its own).
- **The ArkWeb engine load can trip the freeze watchdog.** The first `Web` component in a process loads
  `libarkweb_engine.so` on the main thread; on this phone it sometimes takes > 6 s, the system kills the app
  (`THREAD_BLOCK_6S`, `processExit:1`, fault log under `~/.oniro/faultlogs/`) and the flow that was running fails
  with "wrong-screen" (F20 the first time). The stack is `ld-musl` → `libarkweb_engine.so` → `libace_compatible`
  — it is not app code, and the next run passed. A verify that fails with `kind app_freeze`: re-run before
  hunting for a bug.
- **The server's content type decides how the body arrives.** `python3 -m http.server` serves `.opml` as
  `application/octet-stream`, and the platform's `http` module then hands back `result` as an `ArrayBuffer`
  rather than a string. `model/Http.ets` used to `JSON.stringify` that into `"{}"`, so `parseOpml` got garbage
  and F27 failed with a bare `import failed: {}` in the log. Fixed by decoding a non-string body as UTF-8 with
  `util.TextDecoder` — this also covers feeds served with no or an unknown type. **A bare `{}` in a log line is
  a `JSON.stringify` of an `Error`, so it says nothing: log `e.message`/`e.code` next time.**
- `factory verify --only F27` is the cheap way to check one flow (a minute or so, and F27 needs no seed).
- The **ArkWeb page is the app's own risk**: the reader and `ArticleWeb` both use a `Web` component (the original
  renders the article with Compose text, no WebView at all). Slice 1 chose this and the judge accepted it; a
  later slice could revisit it if the engine load keeps costing flows.
- Android side (for cross-checks): the original's OPML **import is a file picker** (`OpenDocument`), its
  **export is `CreateDocument`** (default name `feeder-export-<date>-<n>.opml`), and the picker filters by the
  OPML mime types — an `.opml` file is offered to it as `application/octet-stream` and will not be listed, so
  push it as `.xml` and poke MediaProvider
  (`adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/x.xml`).
  The emulator must be given a generous timeout when started as a background task (a 20-minute one killed a
  boot mid-work).

## Factory and device notes learned in slice 3
- **A `@Local` that holds a plain class does not re-render when a field of that object changes.** `SettingsStore.get()`
  handed back the same `FeederSettings`, so a row kept its old text after a picker changed a value: F38/F41 failed
  at the *first* wait after the choice (the screenshot showed the sheet closed, the old value still shown).
  `get()` returns a `copy()` now. Any screen that binds a store object needs a fresh reference each time (or the
  class must be `@ObservedV2`).
- **Judge V10–V12** (fixed here): a section header that repeats its only row (use the original's "Text"); margins
  that differ from the sibling screen (Settings' rows sit at 32vp = 16 page + 16 `ListRow`; TextSettings needed
  the same page padding); a preview that reads as clipped (keep it in the one `Scroll`, with bottom padding).
- **The test module's import path is `../../../../main/ets/model/…`** from `ohosTest/ets/test/model/`. Three `../`
  does not resolve; the whole test module then fails to compile and the run reports `0 suite(s) (runner-error)`
  while every flow still passes. `factory verify --tests-only` is the quick check.
- **A resource change (`string.json`) replays every flow**: the factory treats a resource as reachable by any
  screen, so fixing one string costs a whole run. Batch string edits before verifying.
- A plain `factory verify` ran the whole thing (43 flows + 8 route walks + 20 unit tests) in ~13 min here; the
  seed takes ~45 s and the build ~10 s.

## Open items and decisions (with their reasons, for whoever comes next)
- **Q2 (open, default applies)**: the original's own "Feeder News" first-run feed is **not** added — its live
  articles would break the fixed-data flows. Built on: no Feeder News.
- **Q3 (open, default applies)**: FeedList's "Search" bar action keeps the original's magnifier icon though it
  opens Add feed; the original does the same.
- **Q4 (asked in slice 2, default applies)**: the original's OPML **import is a file picker** (`OpenDocument`)
  and shows the parsed feeds in a dialog with OK/Cancel — it has no URL field; its **export** asks the user for a
  location (`CreateDocument`). The port's OpmlImport screen asks for an **OPML URL** and its export writes
  `files/feeder-export.opml` in the app's own storage (the screen, that field and `opml_import` are what F27/F28
  drive — a system file picker cannot be replayed by the walker). Meanwhile: the URL field and the file in app
  storage stay.
- **Left out of slice 2 (deliberately)**: no per-feed option is a stub — Edit feed offers fetch images, notify,
  extra unique IDs, open-with and the block/allow rules. `fullTextByDefault` and `imageUrl` are not in the port's
  `Feed` at all (full text is out of the port, and the image URL is the original's icon feature); OPML reading
  ignores those attributes and OPML writing omits them, which the original's parser defaults — checked on the
  emulator (`.factory/opml-roundtrip/`).
- **Left out of slice 1 (deliberately; their slices own them)**: the reader's **Save article** (bookmarks,
  slice 3), **Fetch full article** (full-text, out of the port), read aloud, translation, the home widget,
  cross-device sync. The reader's overflow has Share and Open in web browser only.
- **Left out of slice 3 (deliberately)**: the original's TextSettings also lets the user **add a font** from a
  file ("Add font…"); the port offers Roboto and System default only (a system file picker cannot be replayed,
  and the font family is proven for the built-ins). The reader's **open browser in split screen** toggle is shown
  at every width; the original shows it only on a >=600dp screen (F40 needs it, so it is there). The
  home-screen widget, read-aloud, translation, OpenAI and Feeder Sync stay out (their slices).
- **Settings and its recorded state**: `s10` is the original's *whole* Settings screen (theme, dynamic colour,
  dark theme, notifications, block list, text, sync, article list, reader, image loading, TTS, OpenAI). The port's
  slice-3 screen shows only the text/article-list/reader/image-loading groups, so `factory review` lists ~17
  original elements not found here — slice 4 closes them. `s10` stays in the Settings `source.states` (it is the
  original's Settings screen).
- **Open judge finding that should stay** (asked, Q3): V9, the search icon; **non-blocking check finding**: the
  kit AppBar's leading buttons (`open_drawer`, `nav_back`) show no accessibility text the layout tree can see
  (labels 0.56) — the kit sets `accessibilityText`, so it is the platform's/kit's part, not a screen's.
- **Not fixed here**: the ArticleWeb page is the article's own page, so its colours are the page's, not the
  app's (force-dark helps but a page that paints white stays white in the bar's dark mode).
