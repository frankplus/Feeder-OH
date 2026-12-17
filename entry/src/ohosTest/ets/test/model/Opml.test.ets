// The OPML format is the contract: an OPML the original exports must import here, and one written here must import
// into the original (model/opml/OpmlWriter.kt + OpmlPullParser.kt). These tests parse the fixed test file the
// recording uses and round-trip what the writer produces.
import { describe, expect, it } from '@ohos/hypium';
import { OpmlError, OpmlFeed, ParsedOpml, parseOpml, writeOpml } from '../../../../main/ets/model/Opml';

// The shared test file, testdata/feeds.opml.
const TEST_OPML: string =
  '<?xml version="1.0" encoding="UTF-8"?>\n' +
  '<opml version="1.1" xmlns:feeder="https://nononsenseapps.com/feeder">\n' +
  '  <head>\n    <title>Feeder Test Feeds</title>\n  </head>\n' +
  '  <body>\n' +
  '    <outline text="News" title="News">\n' +
  '      <outline text="Oniro Daily News" title="Oniro Daily News" type="rss" xmlUrl="http://localhost:8765/rss-news.xml" feeder:notify="true"/>\n' +
  '    </outline>\n' +
  '    <outline text="Tech" title="Tech">\n' +
  '      <outline text="Oniro Tech Blog" title="Oniro Tech Blog" type="rss" xmlUrl="http://localhost:8765/rss-tech.xml"/>\n' +
  '    </outline>\n' +
  '    <outline text="Photos" title="Photos">\n' +
  '      <outline text="Oniro Photo Gallery" title="Oniro Photo Gallery" type="rss" xmlUrl="http://localhost:8765/rss-photos.xml"/>\n' +
  '    </outline>\n' +
  '    <outline text="Blogs" title="Blogs">\n' +
  '      <outline text="Oniro Atom Journal" title="Oniro Atom Journal" type="rss" xmlUrl="http://localhost:8765/atom-blog.xml"/>\n' +
  '    </outline>\n' +
  '    <outline text="Oniro Podcast Notes" title="Oniro Podcast Notes" type="rss" xmlUrl="http://localhost:8765/jsonfeed-podcast.json"/>\n' +
  '  </body>\n</opml>\n';

// What the original writes for a feed with every per-feed option, plus settings and a blocklist.
const FULL_OPML: string =
  '<?xml version="1.0" encoding="UTF-8"?>\n' +
  '<opml version="1.1" xmlns:feeder="https://nononsenseapps.com/feeder">\n' +
  '  <head>\n    <title>\n      Feeder\n    </title>\n  </head>\n' +
  '  <body>\n' +
  '    <outline title="news" text="news">\n' +
  '      <outline feeder:notify="true" feeder:fullTextByDefault="true" feeder:openArticlesWith="reader" feeder:alternateId="true" feeder:fetchOgImages="true" feeder:blockRules="Title=(?i)sponsored&#10;URL=ads &amp; &quot;tracking&quot;" feeder:allowRules="Tag=(?i)linux" title="title" text="title" type="rss" xmlUrl="http://example.com/rss.xml"/>\n' +
  '    </outline>\n' +
  '    <feeder:settings>\n' +
  '      <feeder:setting key="pref_theme" value="night"/>\n' +
  '      <feeder:blocked pattern="foo"/>\n' +
  '      <feeder:blocked pattern="break &quot;xml&quot;"/>\n' +
  '    </feeder:settings>\n' +
  '  </body>\n</opml>\n';

function feedByUrl(feeds: OpmlFeed[], url: string): OpmlFeed {
  for (const f of feeds) {
    if (f.url === url) {
      return f;
    }
  }
  throw new Error('no feed ' + url);
}

export default function opmlTest() {
  describe('OpmlTest', () => {
    it('parsesFeedsAndTagsFromTheTestFile', 0, () => {
      const parsed: ParsedOpml = parseOpml(TEST_OPML);
      expect(parsed.feeds.length).assertEqual(5);
      const news = feedByUrl(parsed.feeds, 'http://localhost:8765/rss-news.xml');
      expect(news.title).assertEqual('Oniro Daily News');
      expect(news.tag).assertEqual('News');
      expect(news.notify).assertTrue();
      const tech = feedByUrl(parsed.feeds, 'http://localhost:8765/rss-tech.xml');
      expect(tech.tag).assertEqual('Tech');
      expect(tech.notify).assertFalse();
      const podcast = feedByUrl(parsed.feeds, 'http://localhost:8765/jsonfeed-podcast.json');
      expect(podcast.tag).assertEqual('');
    })

    it('readsPerFeedOptionsAndRules', 0, () => {
      const parsed: ParsedOpml = parseOpml(FULL_OPML);
      expect(parsed.feeds.length).assertEqual(1);
      const f = parsed.feeds[0];
      expect(f.tag).assertEqual('news');
      expect(f.notify).assertTrue();
      expect(f.openArticlesWith).assertEqual('reader');
      expect(f.alternateId).assertTrue();
      expect(f.fetchOgImages).assertTrue();
      // The parser resolves the character references in the attribute.
      expect(f.blockRules).assertEqual('Title=(?i)sponsored\nURL=ads & "tracking"');
      expect(f.allowRules).assertEqual('Tag=(?i)linux');
    })

    it('readsSettingsAndBlocklist', 0, () => {
      const parsed: ParsedOpml = parseOpml(FULL_OPML);
      expect(parsed.settings.length).assertEqual(1);
      expect(parsed.settings[0].key).assertEqual('pref_theme');
      expect(parsed.settings[0].value).assertEqual('night');
      expect(parsed.blocklist.length).assertEqual(2);
      expect(parsed.blocklist[0]).assertEqual('foo');
      expect(parsed.blocklist[1]).assertEqual('break "xml"');
    })

    it('writesWhatItCanReadBack', 0, () => {
      const feeds: OpmlFeed[] = [
        { url: 'http://localhost:8765/rss-news.xml', title: 'Oniro Daily News', tag: 'News', notify: true, openArticlesWith: 'reader', fetchOgImages: true, alternateId: false, blockRules: 'Title=(?i)sponsored', allowRules: '' },
        { url: 'http://localhost:8765/atom-blog.xml', title: 'Oniro Atom Journal', tag: 'Blogs', notify: false, openArticlesWith: '', fetchOgImages: false, alternateId: false, blockRules: '', allowRules: '' },
        { url: 'http://localhost:8765/loose.xml', title: 'A "loose" & <odd> feed', tag: '', notify: false, openArticlesWith: '', fetchOgImages: false, alternateId: false, blockRules: 'URL=ads & "tracking"\nTag=(?i)linux', allowRules: '' }
      ];
      const out: string = writeOpml(feeds, [{ key: 'pref_theme', value: 'night' }], ['sponsored']);
      const parsed: ParsedOpml = parseOpml(out);
      expect(parsed.feeds.length).assertEqual(3);
      const news = feedByUrl(parsed.feeds, 'http://localhost:8765/rss-news.xml');
      expect(news.tag).assertEqual('News');
      expect(news.notify).assertTrue();
      expect(news.openArticlesWith).assertEqual('reader');
      expect(news.fetchOgImages).assertTrue();
      expect(news.blockRules).assertEqual('Title=(?i)sponsored');
      const loose = feedByUrl(parsed.feeds, 'http://localhost:8765/loose.xml');
      expect(loose.tag).assertEqual('');
      expect(loose.title).assertEqual('A "loose" & <odd> feed');
      expect(loose.blockRules).assertEqual('URL=ads & "tracking"\nTag=(?i)linux');
      expect(parsed.blocklist.length).assertEqual(1);
      expect(parsed.blocklist[0]).assertEqual('sponsored');
    })

    it('groupsFeedsUnderTheirTags', 0, () => {
      const feeds: OpmlFeed[] = [
        { url: 'http://example.com/a', title: 'A', tag: 'News', notify: false, openArticlesWith: '', fetchOgImages: false, alternateId: false, blockRules: '', allowRules: '' },
        { url: 'http://example.com/b', title: 'B', tag: 'News', notify: false, openArticlesWith: '', fetchOgImages: false, alternateId: false, blockRules: '', allowRules: '' },
        { url: 'http://example.com/c', title: 'C', tag: 'Tech', notify: false, openArticlesWith: '', fetchOgImages: false, alternateId: false, blockRules: '', allowRules: '' }
      ];
      const out: string = writeOpml(feeds, [], []);
      expect(out.indexOf('<outline title="News" text="News">') >= 0).assertTrue();
      const newsBlock = out.indexOf('title="News"');
      const a = out.indexOf('http://example.com/a');
      const b = out.indexOf('http://example.com/b');
      const close = out.indexOf('</outline>', newsBlock);
      expect(a > newsBlock && a < close).assertTrue();
      expect(b > newsBlock && b < close).assertTrue();
    })

    it('refusesAPageThatIsNotOpml', 0, () => {
      let threw = false;
      try {
        parseOpml('<!doctype html><html><body><p>hello</p></body></html>');
      } catch (e) {
        threw = e instanceof OpmlError;
      }
      expect(threw).assertTrue();
    })

    it('skipsAFeedWithoutAUrl', 0, () => {
      const xml: string =
        '<opml version="1.1"><body>' +
        '<outline title="no url here"/>' +
        '<outline title="good" xmlUrl="http://example.com/rss"/>' +
        '</body></opml>';
      const parsed: ParsedOpml = parseOpml(xml);
      expect(parsed.feeds.length).assertEqual(1);
      expect(parsed.feeds[0].url).assertEqual('http://example.com/rss');
    })
  })
}
