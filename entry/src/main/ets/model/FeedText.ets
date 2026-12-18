// Small helpers the parsers share: URL resolution, HTML to text, the first image, and a feed date to epoch
// milliseconds (RFC 822 for RSS, ISO 8601 for Atom and JSON Feed).
import { decodeEntities } from './XmlDom';

const MONTHS: string[] = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

export function isImageMime(mime: string): boolean {
  return mime.toLowerCase().startsWith('image/');
}

/** Resolves a possibly relative link against the feed's URL. */
export function resolve(base: string, link: string): string {
  const l = link.trim();
  if (l === '' || l.startsWith('http://') || l.startsWith('https://') || l.startsWith('data:')) {
    return l;
  }
  if (l.startsWith('//')) {
    const scheme = base.startsWith('https://') ? 'https:' : 'http:';
    return scheme + l;
  }
  const i = base.indexOf('://');
  if (i < 0) {
    return l;
  }
  const schemeEnd = i + 3;
  const slash = base.indexOf('/', schemeEnd);
  const origin = slash < 0 ? base : base.slice(0, slash);
  if (l.startsWith('/')) {
    return origin + l;
  }
  const lastSlash = base.lastIndexOf('/');
  const dir = lastSlash >= schemeEnd ? base.slice(0, lastSlash + 1) : origin + '/';
  return dir + l;
}

/** The first <img src> in an HTML body, resolved against the feed's URL. */
export function firstImage(html: string, base: string): string {
  const re = /<img\b[^>]*?\bsrc\s*=\s*["']([^"']+)["']/i;
  const m = re.exec(html);
  if (m === null) {
    return '';
  }
  return resolve(base, decodeEntities(m[1]));
}

/** HTML to plain text: tags dropped, entities decoded, whitespace collapsed (summary, word count). */
export function htmlToText(html: string): string {
  let s = html;
  s = s.replace(/<(script|style)\b[^>]*>[\s\S]*?<\/\1>/gi, ' ');
  s = s.replace(/<br\s*\/?>/gi, ' ');
  s = s.replace(/<\/(p|div|li|h[1-6]|tr|blockquote)>/gi, ' ');
  s = s.replace(/<[^>]*>/g, '');
  s = decodeEntities(s);
  s = s.replace(/\s+/g, ' ');
  return s.trim();
}

/** The list's preview of an article: its summary as plain text, or its content's text when it has no summary. */
export function previewText(summary: string, contentText: string): string {
  const s = htmlToText(summary);
  return s === '' ? contentText : s;
}

/** A feed's date, RFC 822 (RSS) or ISO 8601 (Atom, JSON Feed), to epoch milliseconds. */
export function parseDate(s: string): number {
  const t = s.trim();
  if (t === '') {
    return 0;
  }
  const direct = Date.parse(t);
  if (!isNaN(direct) && direct > 0) {
    return direct;
  }
  const m = /(\d{1,2})\s+([A-Za-z]{3})[a-z]*\s+(\d{2,4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{4}|[+-]\d{2}:\d{2}|[A-Za-z]{1,5})?/.exec(t);
  if (m === null) {
    return 0;
  }
  const day = parseInt(m[1], 10);
  const mon = MONTHS.indexOf(m[2].toLowerCase());
  let year = parseInt(m[3], 10);
  if (year < 100) {
    year += year < 70 ? 2000 : 1900;
  }
  const hh = parseInt(m[4], 10);
  const mm = parseInt(m[5], 10);
  const ss = m[6] === undefined ? 0 : parseInt(m[6], 10);
  if (mon < 0) {
    return 0;
  }
  let tzMin = 0;
  const z = m[7] ?? '';
  if (z.startsWith('+') || z.startsWith('-')) {
    const sign = z.startsWith('-') ? -1 : 1;
    const digits = z.slice(1).replace(':', '');
    tzMin = sign * (parseInt(digits.slice(0, 2), 10) * 60 + parseInt(digits.slice(2, 4), 10));
  } else if (z.toUpperCase() === 'GMT' || z.toUpperCase() === 'UTC' || z.toUpperCase() === 'Z') {
    tzMin = 0;
  }
  return Date.UTC(year, mon, day, hh, mm, ss) - tzMin * 60 * 1000;
}

/** The word count of a text, as Feeder's reading time is computed from it. */
export function wordCount(text: string): number {
  const t = text.trim();
  if (t === '') {
    return 0;
  }
  return t.split(/\s+/).length;
}
