// The feed parsers, ported from Feeder's model/FeedParser.kt (which sits on gofeed) for RSS 2.0/RDF, Atom 1.0 and
// JSON Feed 1.1. Each returns a ParsedFeed; each item becomes a ParsedArticle with the fields Feeder stores
// (id, url, title, content_html, content_text, summary, image, dates, author, tags, attachments, hasFeedImage).
//
// The formats are the contract: the same fixed test feeds parsed here must give what the original's parsers give.
// A failure is typed (FeedError) so the add-feed screen can say which one happened.
import { looksLikeXml, parseXml, XmlNode } from './XmlDom';
import { firstImage, htmlToText, isImageMime, parseDate, previewText, resolve } from './FeedText';

export enum FeedErrorCode {
  InvalidUrl = 'InvalidUrl',
  NotHtml = 'NotHtml',
  UnsupportedContentType = 'UnsupportedContentType',
  HttpError = 'HttpError',
  RSSParseError = 'RSSParseError',
  NoAlternateFeeds = 'NoAlternateFeeds',
  NoBody = 'NoBody'
}

export class FeedError extends Error {
  code: FeedErrorCode;

  constructor(code: FeedErrorCode, message: string) {
    super(message);
    this.code = code;
  }
}

export class ParsedEnclosure {
  url: string = '';
  mimeType: string = '';
  sizeInBytes: number = 0;
  durationInSeconds: number = 0;

  toJson(): string {
    return JSON.stringify({ url: this.url, mime_type: this.mimeType, size_in_bytes: this.sizeInBytes,
      duration_in_seconds: this.durationInSeconds });
  }
}

export class ParsedAuthor {
  name: string = '';
  url: string = '';
  avatar: string = '';
}

export class ParsedArticle {
  id: string = '';
  url: string = '';
  title: string = '';
  contentHtml: string = '';
  contentText: string = '';
  summary: string = '';
  image: string = '';
  datePublished: number = 0;
  dateModified: number = 0;
  author: string = '';
  tags: string[] = [];
  attachments: ParsedEnclosure[] = [];
  hasFeedImage: boolean = false;
}

export class ParsedFeed {
  title: string = '';
  homePageUrl: string = '';
  feedUrl: string = '';
  description: string = '';
  icon: string = '';
  author: string = '';
  items: ParsedArticle[] = [];
}

/** A content type the parser accepts: text, JSON or XML (Feeder's hasFeedContentType). */
export function isFeedContentType(contentType: string): boolean {
  const t = contentType.toLowerCase().split(';')[0].trim();
  if (t.startsWith('text/')) {
    return true;
  }
  return t.endsWith('/json') || t.endsWith('+json') || t.endsWith('/xml') || t.endsWith('+xml');
}

/** Parses a feed body. `contentType` is the response's; `url` resolves relative links and fills feed_url. */
export function parseFeed(body: string, contentType: string, url: string): ParsedFeed {
  const trimmed = body.trimStart();
  if (trimmed.startsWith('{')) {
    return parseJsonFeed(body, url);
  }
  if (looksLikeXml(trimmed)) {
    return parseXmlFeed(body, url);
  }
  throw new FeedError(FeedErrorCode.UnsupportedContentType, 'Not a feed: ' + contentType);
}

function parseXmlFeed(body: string, url: string): ParsedFeed {
  const doc = parseXml(body);
  const root = doc.firstElement();
  if (root === null) {
    throw new FeedError(FeedErrorCode.RSSParseError, 'Empty document');
  }
  if (root.local() === 'feed') {
    return parseAtom(root, url);
  }
  if (root.local() === 'rss') {
    const channel = root.childNamed('channel');
    if (channel === null) {
      throw new FeedError(FeedErrorCode.RSSParseError, 'No channel');
    }
    return parseRss(channel, url);
  }
  if (root.local() === 'RDF') {
    // An RDF feed: <rdf:RDF> holds the channel and the items side by side.
    const feed = parseRss(root, url);
    const channel = root.childNamed('channel');
    if (channel !== null) {
      feed.title = text(channel.textAny(['title']));
      feed.description = text(channel.textAny(['description']));
      feed.homePageUrl = resolve(url, text(channel.textAny(['link'])));
    }
    return feed;
  }
  throw new FeedError(FeedErrorCode.RSSParseError, 'Not a feed: ' + root.local());
}

function parseRss(channel: XmlNode, url: string): ParsedFeed {
  const feed = new ParsedFeed();
  feed.title = text(channel.textAny(['title']));
  feed.homePageUrl = resolve(url, text(channel.textAny(['link'])));
  feed.description = text(channel.textAny(['description']));
  feed.author = text(channel.textAny(['managingEditor', 'creator', 'author']));
  const image = channel.childNamed('image');
  if (image !== null) {
    feed.icon = resolve(url, image.textAny(['url']));
  }
  feed.feedUrl = url;
  for (const item of channel.childrenNamed('item')) {
    const a = new ParsedArticle();
    a.title = text(item.textAny(['title']));
    a.url = resolve(url, text(item.textAny(['link'])));
    a.id = text(item.textAny(['guid']));
    if (a.id === '') {
      a.id = a.url;
    }
    const encoded = item.textAny(['encoded']);
    const description = item.textAny(['description']);
    a.contentHtml = encoded.length > 0 ? encoded : description;
    a.contentText = htmlToText(a.contentHtml);
    a.summary = previewText(description, a.contentText);
    a.datePublished = parseDate(text(item.textAny(['pubDate', 'date', 'issued'])));
    a.dateModified = parseDate(text(item.textAny(['date', 'updated'])));
    if (a.dateModified === 0) {
      a.dateModified = a.datePublished;
    }
    a.author = text(item.textAny(['creator', 'author']));
    a.tags = categoryNames(item);
    // Enclosure
    const enclosure = item.childNamed('enclosure');
    if (enclosure !== null) {
      const e = new ParsedEnclosure();
      e.url = resolve(url, enclosure.attr('url'));
      e.mimeType = enclosure.attr('type');
      e.sizeInBytes = toInt(enclosure.attr('length'));
      a.attachments.push(e);
    }
    a.image = itemImage(item, a, url, feed.icon);
    feed.items.push(a);
  }
  return feed;
}

function parseAtom(root: XmlNode, url: string): ParsedFeed {
  const feed = new ParsedFeed();
  feed.title = text(root.textAny(['title']));
  feed.description = text(root.textAny(['subtitle', 'description']));
  feed.homePageUrl = resolve(url, atomLink(root, 'alternate'));
  feed.feedUrl = resolve(url, atomLink(root, 'self'));
  if (feed.feedUrl === '') {
    feed.feedUrl = url;
  }
  feed.icon = resolve(url, root.textAny(['icon', 'logo']));
  const feedAuthor = root.childNamed('author');
  if (feedAuthor !== null) {
    feed.author = text(feedAuthor.textAny(['name']));
  }
  for (const entry of root.childrenNamed('entry')) {
    const a = new ParsedArticle();
    a.title = text(entry.textAny(['title']));
    a.url = resolve(url, atomLink(entry, 'alternate'));
    a.id = text(entry.textAny(['id']));
    if (a.id === '') {
      a.id = a.url;
    }
    const content = entry.childNamed('content');
    let contentHtml = '';
    if (content !== null) {
      const type = content.attr('type');
      if (type === 'xhtml') {
        const div = content.childAny(['div']);
        contentHtml = div === null ? content.allText() : innerXml(div);
      } else {
        contentHtml = content.allText();
      }
    }
    const summary = entry.textAny(['summary']);
    a.contentHtml = contentHtml.length > 0 ? contentHtml : summary;
    a.contentText = htmlToText(a.contentHtml);
    a.summary = previewText(summary, a.contentText);
    a.datePublished = parseDate(text(entry.textAny(['published', 'updated'])));
    a.dateModified = parseDate(text(entry.textAny(['updated'])));
    if (a.dateModified === 0) {
      a.dateModified = a.datePublished;
    }
    const author = entry.childNamed('author');
    a.author = author !== null ? text(author.textAny(['name'])) : feed.author;
    a.tags = categoryNames(entry);
    const enc = entry.childrenNamed('link');
    for (const l of enc) {
      if (l.attr('rel') === 'enclosure') {
        const e = new ParsedEnclosure();
        e.url = resolve(url, l.attr('href'));
        e.mimeType = l.attr('type');
        e.sizeInBytes = toInt(l.attr('length'));
        a.attachments.push(e);
      }
    }
    a.image = itemImage(entry, a, url, feed.icon);
    feed.items.push(a);
  }
  return feed;
}

interface JsonAuthor { name?: string; url?: string; avatar?: string }

interface JsonAttachment {
  url?: string;
  mime_type?: string;
  size_in_bytes?: number;
  duration_in_seconds?: number;
}

interface JsonItem {
  id?: string;
  url?: string;
  title?: string;
  content_html?: string;
  content_text?: string;
  summary?: string;
  image?: string;
  date_published?: string;
  date_modified?: string;
  author?: JsonAuthor;
  authors?: JsonAuthor[];
  tags?: string[];
  attachments?: JsonAttachment[];
}

interface JsonFeedDoc {
  version?: string;
  title?: string;
  home_page_url?: string;
  feed_url?: string;
  description?: string;
  icon?: string;
  author?: JsonAuthor;
  authors?: JsonAuthor[];
  items?: JsonItem[];
}

function parseJsonFeed(body: string, url: string): ParsedFeed {
  let doc: JsonFeedDoc;
  try {
    doc = JSON.parse(body) as JsonFeedDoc;
  } catch (e) {
    throw new FeedError(FeedErrorCode.RSSParseError, 'Bad JSON feed');
  }
  if (doc === null || doc.items === undefined) {
    throw new FeedError(FeedErrorCode.RSSParseError, 'Bad JSON feed');
  }
  const feed = new ParsedFeed();
  feed.title = nz(doc.title);
  feed.homePageUrl = nz(doc.home_page_url);
  feed.feedUrl = nz(doc.feed_url) === '' ? url : nz(doc.feed_url);
  feed.description = nz(doc.description);
  feed.icon = nz(doc.icon);
  feed.author = jsonAuthorName(doc.author, doc.authors);
  const items = doc.items ?? [];
  for (const it of items) {
    const a = new ParsedArticle();
    a.id = nz(it.id);
    a.url = nz(it.url);
    if (a.id === '') {
      a.id = a.url;
    }
    a.title = nz(it.title);
    a.contentHtml = nz(it.content_html);
    a.contentText = nz(it.content_text) === '' ? htmlToText(a.contentHtml) : nz(it.content_text);
    a.summary = nz(it.summary);
    if (a.summary === '' && a.contentText !== '') {
      a.summary = a.contentText;
    }
    a.image = resolve(url, nz(it.image));
    a.datePublished = parseDate(nz(it.date_published));
    a.dateModified = parseDate(nz(it.date_modified));
    if (a.dateModified === 0) {
      a.dateModified = a.datePublished;
    }
    a.author = jsonAuthorName(it.author, it.authors);
    if (a.author === '') {
      a.author = feed.author;
    }
    a.tags = it.tags ?? [];
    const atts = it.attachments ?? [];
    for (const att of atts) {
      const e = new ParsedEnclosure();
      e.url = nz(att.url);
      e.mimeType = nz(att.mime_type);
      e.sizeInBytes = att.size_in_bytes ?? 0;
      e.durationInSeconds = att.duration_in_seconds ?? 0;
      a.attachments.push(e);
    }
    if (a.image === '' && isImageMime(jsonAttachmentMime(it))) {
      a.image = firstAttachmentImage(a);
    }
    feed.items.push(a);
  }
  return feed;
}

function jsonAttachmentMime(it: JsonItem): string {
  const atts = it.attachments ?? [];
  for (const att of atts) {
    return nz(att.mime_type);
  }
  return '';
}

function firstAttachmentImage(a: ParsedArticle): string {
  for (const e of a.attachments) {
    if (isImageMime(e.mimeType)) {
      return e.url;
    }
  }
  return '';
}

function jsonAuthorName(one: JsonAuthor | undefined, many: JsonAuthor[] | undefined): string {
  if (one !== undefined && nz(one.name) !== '') {
    return nz(one.name);
  }
  const list = many ?? [];
  for (const a of list) {
    if (nz(a.name) !== '') {
      return nz(a.name);
    }
  }
  return '';
}

function categoryNames(node: XmlNode): string[] {
  const out: string[] = [];
  for (const c of node.childrenNamed('category')) {
    const term = c.attr('term');
    const v = term !== '' ? term : text(c.allText());
    if (v !== '') {
      out.push(v);
    }
  }
  return out;
}

function atomLink(node: XmlNode, rel: string): string {
  for (const l of node.childrenNamed('link')) {
    const r = l.attr('rel');
    if (r === rel || (rel === 'alternate' && r === '')) {
      return l.attr('href');
    }
  }
  return '';
}

/** The item's image: an image enclosure, a media thumbnail, the first <img> in the body, else the feed's icon. */
function itemImage(item: XmlNode, a: ParsedArticle, url: string, feedIcon: string): string {
  for (const e of a.attachments) {
    if (isImageMime(e.mimeType)) {
      return e.url;
    }
  }
  const media = item.childAny(['content', 'thumbnail', 'group']);
  if (media !== null) {
    const u = media.attrAny(['url']);
    if (u !== '' && isImageMime(media.attr('type') === '' ? 'image/*' : media.attr('type'))) {
      return resolve(url, u);
    }
  }
  const img = firstImage(a.contentHtml, url);
  if (img !== '') {
    return img;
  }
  if (feedIcon !== '') {
    a.hasFeedImage = true;
    return feedIcon;
  }
  return '';
}

function text(s: string): string {
  return s.trim();
}

function nz(s: string | undefined): string {
  return s === undefined ? '' : s;
}

function toInt(s: string): number {
  const n = parseInt(s, 10);
  return isNaN(n) ? 0 : n;
}

/** The serialized inner XML of a node (for Atom xhtml content). */
function innerXml(node: XmlNode): string {
  let s = '';
  if (node.text !== '') {
    s += node.text;
  }
  for (const c of node.children) {
    s += '<' + c.name + attrsToXml(c) + '>';
    s += innerXml(c);
    s += '</' + c.name + '>';
  }
  return s;
}

function attrsToXml(node: XmlNode): string {
  let s = '';
  for (const entry of node.attrs.entries()) {
    s += ' ' + entry[0] + '="' + entry[1] + '"';
  }
  return s;
}
