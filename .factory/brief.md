# feeder-OH — standing notes

Port of **Feeder** 2.26.0 (spacecowboy/Feeder) to OpenHarmony, bundle `com.oniro.factory.feeder`.
The release the port is made from: git tag `2.26.0`, commit `ecaad4a`, F-Droid build
`app-fdroid-release.apk`, package `com.nononsenseapps.feeder`.

## Where things live
- **Original checkout** (read-only, never change): `/home/francesco/Desktop/oniro/factory-apps/feeder/src/feeder`.
  Its `AGENTS.md` has the architecture (MVVM + unidirectional flow, **Kodein DI**, Room **DB v40**, package map).
- **APK** (recording): `/home/francesco/Desktop/oniro/factory-apps/feeder/apk/app-fdroid-release.apk`.
- **Test data** (shared by both sides, fixed — see below): `/home/francesco/Desktop/oniro/factory-apps/feeder/testdata`.
- **Android emulator** (recording): AVD `factory-android`, shows up as `emulator-5554`. Start it headless:
  `~/Android/Sdk/emulator/emulator -avd factory-android -read-only -no-window -no-audio -no-boot-anim -no-snapshot-save -gpu swiftshader_indirect`
  Wait `adb -s emulator-5554 wait-for-device` then `sys.boot_completed=1`. Stop it when the recording is done.
- **OpenHarmony phone** (verification): `GS6EVCTU800927` — model `Plinius`, API version **26**
  (`OpenHarmony [IP_ADDRESS]`). Any other hdc target (e.g. `0a20230726rpi`) is not this port's. Oniro
  emulator lanes: `oniro-app emulator start --instance <n>`.

## Test data and how to reach it
Serve it from the host (a background task):
`python3 -m http.server 8765 -d /home/francesco/Desktop/oniro/factory-apps/feeder/testdata`

Every file uses the base `http://localhost:8765`, so the feeds and the OPML are **byte-identical on both
sides** (the comparison the port is judged on needs the same articles):
- Emulator: `adb -s emulator-5554 reverse tcp:8765 tcp:8765` (done; redo after an emulator restart).
- Phone: `hdc -t GS6EVCTU800927 rport tcp:8765 tcp:8765`.
- The brief's other forms also work (`[IP_ADDRESS]` on the emulator, `[IP_ADDRESS]:8765` on the phone); to
  use them, `sed -i 's#http://localhost:8765#http://<HOST>:8765#g'` over `*.xml *.json *.opml`.

| File | Format | Contents |
|---|---|---|
| `rss-news.xml` | RSS 2.0 | "Oniro Daily News", 4 items, HTML bodies (images, links, `<ul>`/`<ol>`, block quote), an audio enclosure |
| `rss-tech.xml` | RSS 2.0 | "Oniro Tech Blog", 3 items, `content:encoded`, an audio enclosure |
| `rss-photos.xml` | RSS 2.0 | "Oniro Photo Gallery", 2 items, image enclosures |
| `atom-blog.xml` | Atom 1.0 | "Oniro Atom Journal", 3 entries, feed+entry authors, categories, `content type="html"` |
| `jsonfeed-podcast.json` | JSON Feed 1.1 | "Oniro Podcast Notes", 2 items, authors, tags, attachments |
| `feeds.opml` | OPML 1.1 | the five feeds tagged News/Tech/Photos/Blogs, one uncategorised. Feeder's namespace/format |
| `index.html`, `not-a-feed.html` | HTML | **invalid input**: an HTML page is not a feed; the app must refuse it |
| `images/*.png` | PNG | flat images the bodies reference |

Dates are fixed in Sep/Oct 2026 (well in the past), so "N days ago" is stable within a run. `testdata/README.md`
has the same table.

## The plan (committed)
`factory scope`: **23 rows — 17 in scope across 5 slices, 6 later**. `factory scope check` passes.

Slices (built in this order; a session per slice):
1. **Core reading** — `feed-list` (drawer, tags, unread counts), `add-feed` (URL search + result list),
   `article-list` (cards, read/unread, mark-all-read, swipe), `reader` (HTML, open in browser/custom tab,
   share), `sync` (pull-to-refresh + schedule), `offline-reading`.
2. **Feeds & OPML** — `manage-feed` (edit/delete, per-feed options), `opml` (import & export).
3. **Saved & reading comfort** — `bookmarks`, `list-display` (item style, thumbnails, images-on-wifi, max
   lines, titles only, reading time, mark-read-on-scroll, FAB, paging), `text-settings` (scale, font,
   justify), `reader-options` (open item/links with, adjacent, in-app audio).
4. **Settings** — `appearance` (theme, dark, dynamic), `sync-settings` (resume/Wi-Fi/charging/frequency),
   `sort-and-limits`, `blocklist`.
5. **Notifications** — `notifications` (per-feed, permission).

Later (explicitly out of this port for now, per the brief): `feeder-sync`, `ai-summaries`,
`local-translation`, `read-aloud`, `widget`, `full-text`. Their code is `sync/`, `openai/`,
`TranslationManager`, `ReadAloud*`, `widget/`, `model/FullTextParser` — do not build it.

**Parts** (the four `doc:` seeds — F-points must name them in `parts`, or `factory scope without <row> <part>
--why` them): `opml` → `doc:README.md#features/opml-import-export`; `appearance` →
`doc:README.md#features/material-design`; `notifications` → `doc:README.md#features/notification-support`;
`offline-reading` → `doc:README.md#features/offline-reading`. (The scanner found no `setting:`/`menu:` seeds:
Feeder's settings are Compose, not `res/xml`, so per-setting bookkeeping is not enforced here.)

## The look
`factory look derive` was run → `.factory/look.json`: **accent `#0B8043`**; `type.display` 28,
`type.title` 22, `type.body` 16, `type.secondary` 12; `space.l` 16. No theme exists yet: slice 1's spec
takes it from the brief. Correct a value once the first screens are judged (`factory look correct <token> <value> --why`).

## Recording
`.factory/reference/model.json`: **44 recorded states** of `com.nononsenseapps.feeder` 2.26.0 at `ecaad4a`
(plus a few of other apps it opened).
- The **fresh traversal** (s01–s42) ran from empty data: the empty feed list and its drawer, the
  search/add-feed screen (it typed the sample text, so nothing parsed), the overflow menu, the settings and
  text-settings screens. It ends at **s10**, the notification-permission prompt ("Allow Feeder to send you
  notifications?"); the permission was granted by hand afterwards.
- The app's data was then **seeded by hand** (`adb shell input`: drawer → "Add more feeds?" → type the feed
  URL → Search → tap the result → scroll → OK) with `rss-news.xml`, `atom-blog.xml`, `jsonfeed-podcast.json`,
  and one feed tagged **News** through Edit feed.
- With the data in place a `--follow` pass recorded what the empty run could not: the **article list with
  cards and images** (s44), the **navigation drawer with the tag group and unread counts** (s45), the
  all-feeds list and the **reader** of an article (s46/s47).
- Screens with **no** recorded state: the feed-search **result** card, the **OPML import** screen and its
  file picker, the export confirmation, and the edit-feed screen populated with a real feed. Build them from
  the code.
- **The app adds its own "Feeder News" feed on first run** and syncs it live (its own changelog). Its dates
  change, so do not compare against those articles; it is an original behaviour the port must reproduce
  (add the feed on a fresh install).
- The traversal flips toggles ("Italic" on s22) and puts them back. `NOTE`: s13, s25, s30 are dark.

## Factory and platform notes
- `factory capture --continue` inherits the model's caps: the default `max-states` (40) stopped the first
  `--continue` at once ("state cap reached with 11 actions untried"). Pass `--max-states 400 --max-depth 6`.
- A `--continue` pass whose current screen matches an existing state adds nothing (that state counts as
  already explored). To record a screen the empty run never had, leave the app on it (a different layout
  hash), or use `--follow`.
- `factory capture --follow` records each screen the developer reaches, but only while the app is the top
  activity; if it is backgrounded (one Back too many, or a tap landing on the launcher) it records nothing
  and logs nothing. Keep it in front and check `adb shell dumpsys window | grep mCurrentFocus`.
- The emulator's `uiautomator dump` intermittently fails while the app animates (its "Refreshing" spinner):
  retry (`uiautomator dump --compressed`) and `rm` the old file, or a stale dump is read.
- `factory capture --drop` is the developer's (refused to the agent): a bad state cannot be taken out
  without asking.
- Driving the Android app by hand: `adb -s emulator-5554 shell input tap X Y`, `uiautomator dump`,
  `keyevent 4` (Back). The empty state offers "Open another feed?" / "Add more feeds?"; the search screen's
  field is at (540,390), Search at (540,549), the result card at (540,740); the edit-feed **OK** is at the
  bottom of the scroll (962,2232). `am start -n com.nononsenseapps.feeder/.ui.MainActivity` brings it up;
  it restores the last open article.

## What I learned of this app (for whoever builds it)
- **Parsers are the contract.** `model/FeedParser` uses a gofeed adapter and returns `ParsedFeed`
  (`title, home_page_url, feed_url, description, icon, author, items`); each item → `ParsedArticle`
  (`id`=guid, `url`=link, `title, content_html, content_text, summary, image, date_published,
  date_modified, author, tags`(categories)`, attachments`(enclosures)`, hasFeedImage`). `ParsedEnclosure`
  = `url, mime_type, size_in_bytes, duration_in_seconds`; `ParsedAuthor` = `name, url, avatar`.
  `hasFeedContentType()` accepts `text/*`, `*/json`, `*/xml`. Failures are typed: `NotHTML`,
  `UnsupportedContentType`, `HttpError(code)`, `RSSParseError`, `NoAlternateFeeds`, `NoBody` — a
  non-feed URL must surface one of these (the invalid-input F-points).
- **OPML format** (`model/opml/OpmlWriter.kt` + `OpmlPullParser.kt`): `<opml version="1.1"
  xmlns:feeder="https://nononsenseapps.com/feeder">`, `<head><title>Feeder</title></head>`, `<body>`.
  **Tags are nested `<outline title="Tag">` wrapping feed outlines**; an uncategorised feed is top-level.
  A feed is `<outline type="rss" xmlUrl="…" title="…" />` with optional `feeder:` attrs `notify`,
  `imageUrl`, `fullTextByDefault`, `openArticlesWith`, `alternateId`, `fetchOgImages`, `blockRules`,
  `allowRules` (the parser also accepts them un-namespaced and Flym's `retrieveFullText`). Settings live in
  `<feeder:settings>` as `<feeder:setting key="…" value="…"/>` and `<feeder:blocked pattern="…"/>`. An
  exported OPML must import into the original and the other way round.
- **Navigation** (`ui/compose/navigation/NavigationDestinations.kt`): `SearchFeed`, `TextSettings`,
  `AddFeed`, `EditFeed`, `Settings`, `Feed`, `Article`, `SyncScreen` — the `.register()` pattern.
- **Settings** (`archmodel/SettingsStore.kt`, keys `PREF_*`): theme, darkTheme, dynamicTheme(GUI),
  feedItemStyle(CARD/…), showThumbnails, loadImageOnlyOnWifi, maxLines, listShowOnlyTitles, showReadingTime,
  swipeAsRead(ONLY_FROM_END/…), markAsReadOnScroll, showFab, pagingMode/animatedPaging, syncOnResume,
  syncOnlyOnWifi, syncOnlyOnCharging, syncFrequency(minutes), textScale, font, justifyText,
  maxItemCountPerFeed, defaultOpenItemWith(READER/CUSTOM_TAB/BROWSER), openLinksWith(CUSTOM_TAB/BROWSER),
  openAdjacent, useInAppAudioPlayer, blocklistApplyToSummaries/Links. **Per-feed** (`Feed` entity): notify,
  tag, alternateId, fetchOgImages, fullTextByDefault, openArticlesWith, blockRules, allowRules.
- **DB**: Room v40; entities `Feed`, `FeedItem`, `BlocklistEntry`, `ReadStatusSynced`, `RemoteFeed`,
  `RemoteReadMark`, `SyncDevice`, `SyncRemote` (the last four are the out-of-scope sync).

## Factory / platform notes
_(filled in at the end of this session)_

## What the next session does (slice 1)
1. `factory scope brief --slice 1` — the brief of the slice; then `factory spec guide` and `factory scaffold guide`
   and `factory lessons` before writing.
2. Write `.factory/appspec.json` for slice 1 first (F-points per behaviour, a `seed` for the feeds/articles, a
   `shows` step for the recorded states), `factory spec check` after every change.
3. `factory scaffold --repo <checkout> --icon …`, write the **first screen** (the article list or the drawer)
   yourself, verify on `GS6EVCTU800927`, then hand the rest of the slice's screens to sub-agents with
   "Run `.factory/bin/factory brief <Screen>` in …".
4. `factory verify --device GS6EVCTU800927`, then `factory review`, then commit (signed off
   `Signed-off-by: Francesco Pham <francesco.pham1@h-partners.com>`, no agent trailers).
