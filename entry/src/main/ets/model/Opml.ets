// The subscription list as OPML 1.1: Feeder writes it and reads it back (the original's model/opml/OpmlWriter.kt
// and OpmlPullParser.kt). A tag is an <outline> wrapping its feeds; an untagged feed is a top-level <outline>.
// A feed is <outline type="rss" xmlUrl="…" title="…"> with optional feeder: attributes (notify, openArticlesWith,
// alternateId, fetchOgImages, blockRules, allowRules). Settings and the blocklist live in <feeder:settings>.
//
// Pure text in, pure data out: no storage and no network, so the unit tests drive it directly, and an OPML the
// original exported imports here and one written here imports into the original.
import { decodeEntities, parseXml, XmlNode } from './XmlDom';

export const OPML_FEEDER_NAMESPACE = 'https://nononsenseapps.com/feeder';

/** A feed as OPML carries it: what a feed is, plus its own options. */
export interface OpmlFeed {
  url: string;
  title: string;
  tag: string;
  notify: boolean;
  openArticlesWith: string;
  fetchOgImages: boolean;
  alternateId: boolean;
  blockRules: string;
  allowRules: string;
}

export interface OpmlSetting {
  key: string;
  value: string;
}

/** What an OPML document holds: its feeds, its settings and its blocklist patterns. */
export interface ParsedOpml {
  feeds: OpmlFeed[];
  settings: OpmlSetting[];
  blocklist: string[];
}

/** An OPML file that could not be read at all (not an OPML document). */
export class OpmlError extends Error {
  constructor(message: string) {
    super(message);
  }
}

/** Escapes the XML markup in a text value, as the original's OpmlWriter.escape does. */
export function opmlEscape(s: string): string {
  return s
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&apos;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

/**
 * Escapes a value written inside an attribute. A conformant parser normalizes tab and newline in an attribute to a
 * space, so the original writes them as character references to survive a round trip; escape() runs first because it
 * turns every '&' into "&amp;".
 */
export function opmlEscapeAttribute(s: string): string {
  return opmlEscape(s)
    .replace(/\r\n/g, '\n')
    .replace(/\r/g, '\n')
    .replace(/\n/g, '&#10;')
    .replace(/\t/g, '&#9;');
}

function outline(feed: OpmlFeed, indent: string): string {
  let a: string = ' feeder:notify="' + (feed.notify ? 'true' : 'false') + '"';
  a += ' feeder:openArticlesWith="' + opmlEscape(feed.openArticlesWith) + '"';
  a += ' feeder:alternateId="' + (feed.alternateId ? 'true' : 'false') + '"';
  a += ' feeder:fetchOgImages="' + (feed.fetchOgImages ? 'true' : 'false') + '"';
  if (feed.blockRules.trim() !== '') {
    a += ' feeder:blockRules="' + opmlEscapeAttribute(feed.blockRules) + '"';
  }
  if (feed.allowRules.trim() !== '') {
    a += ' feeder:allowRules="' + opmlEscapeAttribute(feed.allowRules) + '"';
  }
  a += ' title="' + opmlEscape(feed.title) + '"';
  a += ' text="' + opmlEscape(feed.title) + '"';
  a += ' type="rss" xmlUrl="' + opmlEscape(feed.url) + '"';
  return indent + '<outline' + a + '/>\n';
}

function byTagThenTitle(a: OpmlFeed, b: OpmlFeed): number {
  const at: string = a.tag.toLowerCase();
  const bt: string = b.tag.toLowerCase();
  if (at !== bt) {
    return at < bt ? -1 : 1;
  }
  const an: string = a.title.toLowerCase();
  const bn: string = b.title.toLowerCase();
  return an < bn ? -1 : (an > bn ? 1 : 0);
}

/** The whole subscription list as OPML 1.1, feeds grouped under their tags, the untagged ones top-level. */
export function writeOpml(feeds: OpmlFeed[], settings: OpmlSetting[], blocklist: string[]): string {
  const sorted: OpmlFeed[] = feeds.slice().sort(byTagThenTitle);
  const tags: string[] = [];
  for (const f of sorted) {
    if (f.tag !== '' && tags.indexOf(f.tag) < 0) {
      tags.push(f.tag);
    }
  }

  let out: string = '<?xml version="1.0" encoding="UTF-8"?>\n';
  out += '<opml version="1.1" xmlns:feeder="' + OPML_FEEDER_NAMESPACE + '">\n';
  out += '  <head>\n    <title>\n      Feeder\n    </title>\n  </head>\n';
  out += '  <body>\n';
  for (const tag of tags) {
    out += '    <outline title="' + opmlEscape(tag) + '" text="' + opmlEscape(tag) + '">\n';
    for (const f of sorted) {
      if (f.tag === tag) {
        out += outline(f, '      ');
      }
    }
    out += '    </outline>\n';
  }
  for (const f of sorted) {
    if (f.tag === '') {
      out += outline(f, '    ');
    }
  }
  if (settings.length > 0 || blocklist.length > 0) {
    out += '    <feeder:settings>\n';
    for (const s of settings) {
      out += '      <feeder:setting key="' + opmlEscape(s.key) + '" value="' + opmlEscape(s.value) + '"/>\n';
    }
    for (const b of blocklist) {
      out += '      <feeder:blocked pattern="' + opmlEscape(b) + '"/>\n';
    }
    out += '    </feeder:settings>\n';
  }
  out += '  </body>\n</opml>\n';
  return out;
}

function attrText(node: XmlNode, name: string): string {
  return decodeEntities(node.attrAny([name])).trim();
}

function boolAttr(node: XmlNode, names: string[]): boolean {
  return decodeEntities(node.attrAny(names)).trim().toLowerCase() === 'true';
}

function strAttr(node: XmlNode, names: string[]): string {
  return decodeEntities(node.attrAny(names));
}

function hasScheme(url: string): boolean {
  return /^[a-zA-Z][a-zA-Z0-9+.-]*:[^\s]/.test(url);
}

function readOutline(node: XmlNode, tag: string, out: ParsedOpml): void {
  const xmlUrl: string = decodeEntities(node.attrAny(['xmlUrl'])).trim();
  if (xmlUrl !== '') {
    // A feed outline. The URL is required; one without a URL is skipped, as the original does.
    if (hasScheme(xmlUrl)) {
      const title: string = attrText(node, 'title') !== '' ? attrText(node, 'title') : attrText(node, 'text');
      out.feeds.push({
        url: xmlUrl,
        title: title === '' ? xmlUrl : title,
        tag: tag,
        notify: boolAttr(node, ['notify']),
        openArticlesWith: strAttr(node, ['openArticlesWith']),
        fetchOgImages: boolAttr(node, ['fetchOgImages']),
        alternateId: boolAttr(node, ['alternateId']),
        blockRules: strAttr(node, ['blockRules']),
        allowRules: strAttr(node, ['allowRules']),
      });
    }
    return;
  }
  // A tag outline: its title is the tag of every feed under it, at any depth.
  const nestedTag: string = attrText(node, 'title') !== '' ? attrText(node, 'title') : attrText(node, 'text');
  for (const child of node.children) {
    if (child.local() === 'outline') {
      readOutline(child, nestedTag, out);
    }
  }
}

function readSettings(node: XmlNode, out: ParsedOpml): void {
  for (const child of node.children) {
    if (child.local() === 'setting') {
      const key: string = decodeEntities(child.attrAny(['key'])).trim();
      if (key !== '') {
        out.settings.push({ key: key, value: decodeEntities(child.attrAny(['value'])) });
      }
    } else if (child.local() === 'blocked') {
      const pattern: string = decodeEntities(child.attrAny(['pattern']));
      if (pattern.trim() !== '') {
        out.blocklist.push(pattern);
      }
    }
  }
}

function parseOnce(xml: string): ParsedOpml {
  const doc: XmlNode = parseXml(xml);
  const opmlNode: XmlNode | null = doc.childNamed('opml');
  if (opmlNode === null) {
    throw new OpmlError('Not an OPML document');
  }
  const body: XmlNode | null = opmlNode.childNamed('body');
  if (body === null) {
    throw new OpmlError('Not an OPML document');
  }
  const out: ParsedOpml = { feeds: [], settings: [], blocklist: [] };
  for (const child of body.children) {
    if (child.local() === 'outline') {
      readOutline(child, '', out);
    } else if (child.local() === 'settings') {
      readSettings(child, out);
    }
  }
  return out;
}

/**
 * Reads an OPML 1.1 document. A document whose attributes carry raw markup is retried with every outline
 * reduced to its url and type, as the original's parseInputStreamWithFallback does.
 */
export function parseOpml(xml: string): ParsedOpml {
  try {
    return parseOnce(xml);
  } catch (e) {
    const reduced: string = xml.replace(/<outline[^>]*?xmlUrl="([^"]+)"[^>]*?\/>/g, '<outline xmlUrl="$1" type="rss" />');
    if (reduced !== xml) {
      return parseOnce(reduced);
    }
    throw e as Error;
  }
}
