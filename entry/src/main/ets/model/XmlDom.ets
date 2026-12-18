// A small XML reader, enough for feeds (RSS 2.0, RDF and Atom). It builds a node tree from the text, handling
// declarations, comments, CDATA, entities and namespaced names. The SDK's XmlPullParser gives attributes no name,
// so the tree is built here. Elements are matched by their local name (after the ':'), as gofeed does, so an RSS
// feed's <content:encoded> is found as "encoded" whatever prefix the feed uses.

export class XmlNode {
  name: string = '';
  attrs: Map<string, string> = new Map<string, string>();
  children: XmlNode[] = [];
  text: string = '';
  parent: XmlNode | null = null;

  constructor(name: string, parent: XmlNode | null) {
    this.name = name;
    this.parent = parent;
  }

  /** The name without its namespace prefix. */
  local(): string {
    const i = this.name.indexOf(':');
    return i >= 0 ? this.name.slice(i + 1) : this.name;
  }

  attr(name: string): string {
    const v = this.attrs.get(name);
    return v === undefined ? '' : v;
  }

  /** The value of the first attribute whose local name is one of these. */
  attrAny(names: string[]): string {
    for (const n of names) {
      const v = this.attrs.get(n);
      if (v !== undefined) {
        return v;
      }
    }
    for (const n of names) {
      for (const entry of this.attrs.entries()) {
        const local = localNameOf(entry[0]);
        if (local === n) {
          return entry[1];
        }
      }
    }
    return '';
  }

  childNamed(name: string): XmlNode | null {
    for (const c of this.children) {
      if (c.local() === name) {
        return c;
      }
    }
    return null;
  }

  childAny(names: string[]): XmlNode | null {
    for (const c of this.children) {
      for (const n of names) {
        if (c.local() === n) {
          return c;
        }
      }
    }
    return null;
  }

  childrenNamed(name: string): XmlNode[] {
    const out: XmlNode[] = [];
    for (const c of this.children) {
      if (c.local() === name) {
        out.push(c);
      }
    }
    return out;
  }

  /** The text of the first child whose local name is one of these (its own text plus its descendants'). */
  textAny(names: string[]): string {
    const c = this.childAny(names);
    return c === null ? '' : c.allText();
  }

  /** Every text node under this node, concatenated (for a title that holds nested markup). */
  allText(): string {
    if (this.children.length === 0) {
      return this.text;
    }
    let s = this.text;
    for (const c of this.children) {
      s += c.allText();
    }
    return s;
  }

  /** The first direct child that is an element (skips text-only pseudo children). */
  firstElement(): XmlNode | null {
    for (const c of this.children) {
      return c;
    }
    return null;
  }
}

function localNameOf(name: string): string {
  const i = name.indexOf(':');
  return i >= 0 ? name.slice(i + 1) : name;
}

function isSpace(ch: string): boolean {
  return ch === ' ' || ch === '\t' || ch === '\n' || ch === '\r';
}

// The HTML entities of U+00A0 to U+00FF, in code point order.
const LATIN1_ENTITIES: string = 'nbsp iexcl cent pound curren yen brvbar sect uml copy ordf laquo not shy reg macr deg plusmn sup2 ' +
  'sup3 acute micro para middot cedil sup1 ordm raquo frac14 frac12 frac34 iquest Agrave Aacute Acirc ' +
  'Atilde Auml Aring AElig Ccedil Egrave Eacute Ecirc Euml Igrave Iacute Icirc Iuml ETH Ntilde Ograve ' +
  'Oacute Ocirc Otilde Ouml times Oslash Ugrave Uacute Ucirc Uuml Yacute THORN szlig agrave aacute ' +
  'acirc atilde auml aring aelig ccedil egrave eacute ecirc euml igrave iacute icirc iuml eth ntilde ' +
  'ograve oacute ocirc otilde ouml divide oslash ugrave uacute ucirc uuml yacute thorn yuml';

// The punctuation and symbols feeds write by name, as name and code point.
const OTHER_ENTITIES: string = 'OElig 338 oelig 339 Scaron 352 scaron 353 Yuml 376 circ 710 tilde 732 ' +
  'ensp 8194 emsp 8195 thinsp 8201 zwnj 8204 zwj 8205 lrm 8206 rlm 8207 ndash 8211 mdash 8212 lsquo 8216 ' +
  'rsquo 8217 sbquo 8218 ldquo 8220 rdquo 8221 bdquo 8222 dagger 8224 Dagger 8225 bull 8226 hellip 8230 ' +
  'permil 8240 prime 8242 Prime 8243 lsaquo 8249 rsaquo 8250 euro 8364 trade 8482 larr 8592 uarr 8593 ' +
  'rarr 8594 darr 8595 harr 8596 minus 8722 infin 8734 asymp 8776 ne 8800 le 8804 ge 8805';

function namedEntities(): Map<string, string> {
  const out: Map<string, string> = new Map<string, string>();
  const latin: string[] = LATIN1_ENTITIES.split(' ');
  for (let i = 0; i < latin.length; i++) {
    out.set(latin[i], String.fromCharCode(0xA0 + i));
  }
  const other: string[] = OTHER_ENTITIES.split(' ');
  for (let i = 0; i + 1 < other.length; i += 2) {
    out.set(other[i], String.fromCharCode(parseInt(other[i + 1], 10)));
  }
  out.set('amp', '&');
  out.set('lt', '<');
  out.set('gt', '>');
  out.set('quot', '"');
  out.set('apos', '\'');
  // A plain space, so that collapsing whitespace treats it as one.
  out.set('nbsp', ' ');
  return out;
}

const NAMED_ENTITIES: Map<string, string> = namedEntities();

/** The character of a numeric reference, or the reference as written when it names none. */
function fromCode(code: number, written: string): string {
  return isNaN(code) || code <= 0 || code > 0x10FFFF ? written : String.fromCodePoint(code);
}

/** Decodes the XML and HTML entities a feed uses. */
export function decodeEntities(s: string): string {
  if (s.indexOf('&') < 0) {
    return s;
  }
  let out = '';
  let i = 0;
  const n = s.length;
  while (i < n) {
    const amp = s.indexOf('&', i);
    if (amp < 0) {
      out += s.slice(i);
      break;
    }
    out += s.slice(i, amp);
    const semi = s.indexOf(';', amp + 1);
    if (semi < 0 || semi - amp > 12) {
      out += '&';
      i = amp + 1;
      continue;
    }
    const body = s.slice(amp + 1, semi);
    const written = '&' + body + ';';
    if (body.startsWith('#x') || body.startsWith('#X')) {
      out += fromCode(parseInt(body.slice(2), 16), written);
    } else if (body.startsWith('#')) {
      out += fromCode(parseInt(body.slice(1), 10), written);
    } else {
      out += NAMED_ENTITIES.get(body) ?? written;
    }
    i = semi + 1;
  }
  return out;
}

/** Parses XML text into a document node whose children are the top-level elements. */
export function parseXml(src: string): XmlNode {
  const doc = new XmlNode('#document', null);
  let cur: XmlNode = doc;
  let i = 0;
  const n = src.length;
  while (i < n) {
    const lt = src.indexOf('<', i);
    if (lt < 0) {
      cur.text += decodeEntities(src.slice(i));
      break;
    }
    if (lt > i) {
      cur.text += decodeEntities(src.slice(i, lt));
    }
    i = lt;
    if (src.startsWith('<!--', i)) {
      const e = src.indexOf('-->', i + 4);
      i = e < 0 ? n : e + 3;
      continue;
    }
    if (src.startsWith('<![CDATA[', i)) {
      const e = src.indexOf(']]>', i + 9);
      const end = e < 0 ? n : e;
      cur.text += src.slice(i + 9, end);
      i = e < 0 ? n : e + 3;
      continue;
    }
    if (src.startsWith('<!', i)) {
      const e = src.indexOf('>', i + 2);
      i = e < 0 ? n : e + 1;
      continue;
    }
    if (src.startsWith('<?', i)) {
      const e = src.indexOf('?>', i + 2);
      i = e < 0 ? n : e + 2;
      continue;
    }
    if (src.startsWith('</', i)) {
      const e = src.indexOf('>', i + 2);
      const name = src.slice(i + 2, e < 0 ? n : e).trim();
      let p: XmlNode | null = cur;
      while (p !== null && p !== doc && p.name !== name) {
        p = p.parent;
      }
      if (p !== null && p !== doc) {
        cur = p.parent === null ? doc : p.parent;
      }
      i = e < 0 ? n : e + 1;
      continue;
    }
    // A start tag.
    let j = i + 1;
    const ns = j;
    while (j < n && !isSpace(src[j]) && src[j] !== '/' && src[j] !== '>') {
      j++;
    }
    const node = new XmlNode(src.slice(ns, j), cur);
    let selfClose = false;
    while (j < n) {
      while (j < n && isSpace(src[j])) {
        j++;
      }
      if (j < n && src[j] === '/') {
        selfClose = true;
        j++;
        continue;
      }
      if (j < n && src[j] === '>') {
        j++;
        break;
      }
      const as = j;
      while (j < n && src[j] !== '=' && !isSpace(src[j]) && src[j] !== '>' && src[j] !== '/') {
        j++;
      }
      const an = src.slice(as, j);
      while (j < n && isSpace(src[j])) {
        j++;
      }
      if (j < n && src[j] === '=') {
        j++;
        while (j < n && isSpace(src[j])) {
          j++;
        }
        if (j < n && (src[j] === '"' || src[j] === '\'')) {
          const q = src[j];
          j++;
          const vs = j;
          while (j < n && src[j] !== q) {
            j++;
          }
          node.attrs.set(an, decodeEntities(src.slice(vs, j)));
          if (j < n) {
            j++;
          }
        } else {
          const vs = j;
          while (j < n && !isSpace(src[j]) && src[j] !== '>') {
            j++;
          }
          node.attrs.set(an, decodeEntities(src.slice(vs, j)));
        }
      } else if (an.length > 0) {
        node.attrs.set(an, '');
      }
    }
    cur.children.push(node);
    if (!selfClose) {
      cur = node;
    }
    i = j;
  }
  return doc;
}

/** Whether text looks like XML (a feed), not HTML or JSON. */
export function looksLikeXml(body: string): boolean {
  const t = body.trimStart();
  return t.startsWith('<');
}

/** Whether text looks like an HTML document rather than a feed. */
export function looksLikeHtml(body: string): boolean {
  const head = body.slice(0, 512).toLowerCase();
  return head.indexOf('<!doctype html') >= 0 || head.indexOf('<html') >= 0;
}
