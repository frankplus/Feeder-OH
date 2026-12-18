// The feed formats are the contract: these tests parse the same fixed test feeds the recording uses (inlined in
// FeedSamples.ets) and check that RSS, Atom and JSON Feed come out as the original's parsers (gofeed on Feeder's
// model/FeedParser.kt) give them.
import { describe, expect, it } from '@ohos/hypium';
import { ATOM_BLOG, JSON_FEED, NOT_A_FEED, RSS_NEWS, RSS_TECH } from './FeedSamples';
import {
  FeedError, FeedErrorCode, isFeedContentType, ParsedArticle, ParsedFeed, parseFeed
} from '../../../../main/ets/model/FeedParser';
import { htmlToText, parseDate, wordCount } from '../../../../main/ets/model/FeedText';

function item(feed: ParsedFeed, i: number): ParsedArticle {
  return feed.items[i];
}

export default function feedParserTest() {
  describe('FeedParserTest', () => {
    it('parsesRssNews', 0, () => {
      const feed = parseFeed(RSS_NEWS, 'application/rss+xml', 'http://localhost:8765/rss-news.xml');
      expect(feed.title).assertEqual('Oniro Daily News');
      expect(feed.homePageUrl).assertEqual('http://localhost:8765/news/');
      expect(feed.description).assertEqual('Fixed test feed: general news with rich HTML bodies.');
      expect(feed.items.length).assertEqual(4);
      const first = item(feed, 0);
      expect(first.title).assertEqual('OpenHarmony 5.0 ships with a new ArkUI renderer');
      expect(first.id).assertEqual('news-0001');
      expect(first.url).assertEqual('http://localhost:8765/news/ohos-5');
      expect(first.contentHtml.indexOf('<ul>') >= 0).assertTrue();
      expect(first.contentHtml.indexOf('<blockquote>') >= 0).assertTrue();
      expect(first.contentHtml.indexOf('<img') >= 0).assertTrue();
      expect(first.summary).assertEqual('A shorter summary that appears in the article list.');
      expect(first.author).assertEqual('Alice Reporter');
      expect(first.tags.length).assertEqual(2);
      expect(first.tags[0]).assertEqual('OpenHarmony');
      expect(first.tags[1]).assertEqual('Releases');
      expect(first.image).assertEqual('http://localhost:8765/images/news.jpg.png');
      expect(first.attachments.length).assertEqual(1);
      expect(first.attachments[0].url).assertEqual('http://localhost:8765/audio/news-brief.mp3');
      expect(first.attachments[0].mimeType).assertEqual('audio/mpeg');
      expect(first.attachments[0].sizeInBytes).assertEqual(204800);
      expect(first.contentText.indexOf('<') < 0).assertTrue();
      expect(first.contentText.indexOf('OpenHarmony 5.0') >= 0).assertTrue();
    })

    it('parsesRssTechContentEncoded', 0, () => {
      const feed = parseFeed(RSS_TECH, 'application/rss+xml', 'http://localhost:8765/rss-tech.xml');
      expect(feed.title).assertEqual('Oniro Tech Blog');
      expect(feed.items.length).assertEqual(3);
      const first = item(feed, 0);
      expect(first.contentHtml.indexOf('<h3>') >= 0).assertTrue();
      expect(first.contentHtml.indexOf('&lt;content:encoded&gt;') >= 0).assertTrue();
    })

    it('parsesAtom', 0, () => {
      const feed = parseFeed(ATOM_BLOG, 'application/atom+xml', 'http://localhost:8765/atom-blog.xml');
      expect(feed.title).assertEqual('Oniro Atom Journal');
      expect(feed.feedUrl).assertEqual('http://localhost:8765/atom-blog.xml');
      expect(feed.homePageUrl).assertEqual('http://localhost:8765/atom/');
      expect(feed.icon).assertEqual('http://localhost:8765/images/atom.png');
      expect(feed.author).assertEqual('Frank Writer');
      expect(feed.items.length).assertEqual(3);
      const first = item(feed, 0);
      expect(first.id).assertEqual('urn:uuid:atom-entry-0001');
      expect(first.url).assertEqual('http://localhost:8765/atom/journal');
      expect(first.author).assertEqual('Frank Writer');
      expect(first.tags.length).assertEqual(2);
      expect(first.tags[0]).assertEqual('Journal');
      expect(first.contentHtml.indexOf('<ul>') >= 0).assertTrue();
      const second = item(feed, 1);
      expect(second.author).assertEqual('Grace Editor');
      expect(second.image).assertEqual('http://localhost:8765/images/news.jpg.png');
    })

    it('parsesJsonFeed', 0, () => {
      const feed = parseFeed(JSON_FEED, 'application/feed+json', 'http://localhost:8765/jsonfeed-podcast.json');
      expect(feed.title).assertEqual('Oniro Podcast Notes');
      expect(feed.homePageUrl).assertEqual('http://localhost:8765/podcast/');
      expect(feed.author).assertEqual('Heidi Host');
      expect(feed.items.length).assertEqual(2);
      const first = item(feed, 0);
      expect(first.id).assertEqual('podcast-0001');
      expect(first.url).assertEqual('http://localhost:8765/podcast/episode-1');
      expect(first.summary).assertEqual('A conversation about the open web, syndication and why RSS refuses to die.');
      expect(first.tags.length).assertEqual(2);
      expect(first.tags[0]).assertEqual('Podcast');
      expect(first.attachments.length).assertEqual(1);
      expect(first.attachments[0].mimeType).assertEqual('audio/mpeg');
      expect(first.attachments[0].durationInSeconds).assertEqual(305);
      expect(first.contentText).assertEqual('In this episode we talk about syndication and the open web. Why feeds endure. What replaced them. Own your reading list.');
      const second = item(feed, 1);
      expect(second.author).assertEqual('Heidi Host');
    })

    it('datesParseFromEveryFormat', 0, () => {
      const rss = parseFeed(RSS_NEWS, 'application/rss+xml', 'http://localhost:8765/rss-news.xml');
      expect(item(rss, 0).datePublished).assertEqual(Date.UTC(2026, 9, 1, 8, 0, 0));
      const atom = parseFeed(ATOM_BLOG, 'application/atom+xml', 'http://localhost:8765/atom-blog.xml');
      expect(item(atom, 0).datePublished).assertEqual(Date.UTC(2026, 9, 3, 10, 0, 0));
      const json = parseFeed(JSON_FEED, 'application/feed+json', 'http://localhost:8765/jsonfeed-podcast.json');
      expect(item(json, 0).datePublished).assertEqual(Date.UTC(2026, 9, 1, 6, 0, 0));
    })

    it('summariesArePlainText', 0, () => {
      const html = '&lt;p&gt;Article URL: &lt;a href="https://x.y"&gt;https://x.y&lt;/a&gt;&lt;/p&gt;';
      const rss = parseFeed('<rss><channel><title>t</title>' +
        '<item><guid>1</guid><description>' + html + '</description></item>' +
        '<item><guid>2</guid><encoded><![CDATA[<p>Only <b>content</b></p>]]></encoded></item>' +
        '</channel></rss>', 'application/rss+xml', 'http://localhost/rss.xml');
      expect(item(rss, 0).summary).assertEqual('Article URL: https://x.y');
      expect(item(rss, 0).contentHtml.startsWith('<p>')).assertTrue();
      expect(item(rss, 1).summary).assertEqual('Only content');
      const atom = parseFeed('<feed><title>t</title>' +
        '<entry><id>1</id><summary type="html">' + html + '</summary></entry>' +
        '<entry><id>2</id><content type="html">&lt;p&gt;Only content&lt;/p&gt;</content></entry>' +
        '</feed>', 'application/atom+xml', 'http://localhost/atom.xml');
      expect(item(atom, 0).summary).assertEqual('Article URL: https://x.y');
      expect(item(atom, 1).summary).assertEqual('Only content');
    })

    it('entitiesDecode', 0, () => {
      expect(htmlToText('It&rsquo;s &mdash; caf&eacute;&hellip; &Eacute; &yuml;'))
        .assertEqual('It\u2019s \u2014 caf\u00e9\u2026 \u00c9 \u00ff');
      expect(htmlToText('&#128640; &#x1F680; &#8217;')).assertEqual('\u{1F680} \u{1F680} \u2019');
      expect(htmlToText('&#1114112; &bogus; a &amp;lt; b')).assertEqual('&#1114112; &bogus; a &lt; b');
    })

    it('htmlIsNotAFeed', 0, () => {
      let code = '';
      try {
        parseFeed(NOT_A_FEED, 'text/html', 'http://localhost:8765/not-a-feed.html');
      } catch (e) {
        code = (e as FeedError).code;
      }
      expect(code).assertEqual(FeedErrorCode.RSSParseError);
    })

    it('contentTypeGate', 0, () => {
      expect(isFeedContentType('application/rss+xml')).assertTrue();
      expect(isFeedContentType('application/atom+xml; charset=utf-8')).assertTrue();
      expect(isFeedContentType('application/feed+json')).assertTrue();
      expect(isFeedContentType('text/xml')).assertTrue();
      expect(isFeedContentType('image/png')).assertFalse();
      expect(isFeedContentType('application/pdf')).assertFalse();
    })

    it('readingTimeAndText', 0, () => {
      expect(wordCount('one two three')).assertEqual(3);
      expect(wordCount('   ')).assertEqual(0);
      expect(htmlToText('<p>Hello <b>world</b></p><ul><li>One</li><li>Two</li></ul>'))
        .assertEqual('Hello world One Two');
      expect(parseDate('Wed, 01 Oct 2026 08:00:00 +0000')).assertEqual(Date.UTC(2026, 9, 1, 8, 0, 0));
      expect(parseDate('')).assertEqual(0);
    })
  })
}
