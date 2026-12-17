# feeder-OH — standing notes

Port of **Feeder** 2.26.0 (spacecowboy/Feeder) to OpenHarmony, bundle `com.oniro.factory.feeder`.
The release the port is made from: git tag `2.26.0`, commit `ecaad4a`, F-Droid build
`app-fdroid-release.apk`, package `com.nononsenseapps.feeder`.

**Slice 1 (core reading) is built and verified.** `factory verify --device GS6EVCTU800927` last passed
2026-12-17 (nothing failed: 24/24 flows, 10/10 unit tests, Q 0.960). Slices 2–5 are the next sessions'.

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
2. **Feeds & OPML** (next): `manage-feed` (edit/delete, per-feed options), `opml` (import & export).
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

## What the next session does (slice 2: manage-feed + opml)
1. `factory scope brief --slice 2`, `factory spec guide`, `factory scaffold guide`, `factory lessons`.
2. Add to `.factory/appspec.json`: the EditFeed/Subscribe screen (`manage-feed`) and the OPML import/export
   screens (`opml`), with F-points, routes and the OPML part; `factory spec check` after each change.
   `factory scaffold` then adds the new screen stubs (it won't overwrite what is written).
3. **The store needs new methods** (not in the slice-1 contract): `updateFeed(feed)`, `deleteFeed(feedId)`,
   `setNotify(feedId, on)`, and OPML `exportOpml(): Promise<string>`, `importOpml(xml): Promise<number>`.
   Add them to the store in `model/FeedStore.ets` and to the spec's `stores`.
4. The Add feed screen already has Title and Tag fields; slice 2's Edit feed should reuse the same shape and
   the original's per-feed options (`notify`, `alternateId`, `fetchOgImages`, `fullTextByDefault`,
   `openArticlesWith`, `blockRules`, `allowRules` — most stay out until their slice, but keep the entity
   fields ready).
5. Verify (`factory verify --device GS6EVCTU800927`), review, re-judge, commit (signed off
   `Signed-off-by: Francesco Pham <francesco.pham1@h-partners.com>`, no agent trailers).

## The look
`factory look derive` → `.factory/look.json`: accent `#0B8043`; type.display 28, type.title 22, type.body 16,
type.secondary 12, space.l 16. The theme (`ets/theme/Theme.ets`) takes them. The last verify: dark 1.00,
contrast 1.00. The vision judge is happy with the look now; the only open judge finding is asked (Q3).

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

## Open items and decisions (with their reasons, for whoever comes next)
- **Q2 (open, default applies)**: the original's own "Feeder News" first-run feed is **not** added — its live
  articles would break the fixed-data flows. Built on: no Feeder News.
- **Q3 (open, default applies)**: FeedList's "Search" bar action keeps the original's magnifier icon though it
  opens Add feed; the original does the same.
- **Left out of slice 1 (deliberately; their slices own them)**: the reader's **Save article** (bookmarks,
  slice 3), **Fetch full article** (full-text, out of the port), read aloud, translation, the home widget,
  cross-device sync. The reader's overflow has Share and Open in web browser only.
- **Open judge finding that should stay** (asked, Q3): the search icon; **non-blocking check finding**: the
  kit AppBar's leading buttons (`open_drawer`, `nav_back`) show no accessibility text the layout tree can see
  (labels 0.56) — the kit sets `accessibilityText`, so it is the platform's/kit's part, not a screen's.
- **Not fixed here**: the ArticleWeb page is the article's own page, so its colours are the page's, not the
  app's (force-dark helps but a page that paints white stays white in the bar's dark mode).
