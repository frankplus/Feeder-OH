# OPML round trip, checked against the original (slice 2, 2026-12-17)

The `opml` feature's contract is that a subscription list written by one side reads on the other. The parsers and
the writer are unit-tested (`entry/src/ohosTest/ets/test/model/Opml.test.ets`); this is the end-to-end check with
Feeder 2.26.0 itself, run on the Android emulator (`factory-android`, F-Droid APK) against the port on
`GS6EVCTU800927`.

## The port's export reads into the original

1. On the phone: seeded the port with the shared test feeds through its own OPML import
   (`http://localhost:8765/feeds.opml`, which showed "Import 5 feeds with 4 tags?"), then "Export feeds to OPML".
2. Pulled the file the port wrote — `port-export.opml` here (1568 bytes):
   `hdc -t GS6EVCTU800927 file recv /data/app/el2/100/base/com.oniro.factory.feeder/haps/entry/files/feeder-export.opml`
3. Pushed it to the emulator as a `.xml` (the original's file picker filters by the OPML mime types, and an
   `.opml` extension is offered to it as `application/octet-stream`, which it will not show) and picked it in the
   original's "Import feeds from OPML".
4. The original's drawer then showed, with their tags: **Blogs 3, News 4, Photos 2, Tech 3**, the uncategorised
   **Oniro Podcast Notes 2**, and its own **Feeder News**. Every count matches the fixed test data
   (`rss-tech.xml` has 3 items, `rss-news.xml` 4, `rss-photos.xml` 2, `atom-blog.xml` 3,
   `jsonfeed-podcast.json` 2).

## The original's export reads into the port

1. On the emulator: the original (having imported the feeds above) wrote its own list with "Export feeds to
   OPML" — `original-export.opml` here (2345 bytes), pulled from `/sdcard/Download/`.
2. Served it from the static test server as `http://localhost:8765/original-export.opml`.
3. On the phone the port's "Import feeds from OPML" then showed **"Import 6 feeds with 4 tags?"** and listed
   them; OK added them, and the drawer showed **Blogs 3, News 4, Photos 2, Tech 3** plus Feeder News and the
   uncategorised Oniro Podcast Notes.

## What the two files show about the format

Same shape on both sides: `<opml version="1.1" xmlns:feeder="https://nononsenseapps.com/feeder">`, a `<head>` with
`<title>Feeder</title>`, tag outlines wrapping their feeds, an untagged feed at the top level, feeds as
`<outline type="rss" xmlUrl="…" title="…" text="…">` plus `feeder:` attributes, whitespace in an attribute
written as `&#10;`/`&#9;`, and settings/blocklist under `<feeder:settings>`.

The original writes two attributes the port does not (`feeder:imageUrl`, `feeder:fullTextByDefault`, both from
features the port leaves out); the port's parser ignores unknown `feeder:` attributes and reads the rest, which
the emulator check above exercises. The port writes `feeder:notify`/`feeder:openArticlesWith`/`feeder:alternateId`/
`feeder:fetchOgImages` on every feed as the original does, and the original reads them.
