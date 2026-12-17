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

/** Decodes the XML entities a feed uses. */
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
    if (body === 'amp') {
      out += '&';
    } else if (body === 'lt') {
      out += '<';
    } else if (body === 'gt') {
      out += '>';
    } else if (body === 'quot') {
      out += '"';
    } else if (body === 'apos') {
      out += '\'';
    } else if (body === 'nbsp') {
      out += ' ';
    } else if (body.startsWith('#x') || body.startsWith('#X')) {
      const code = parseInt(body.slice(2), 16);
      out += isNaN(code) ? ('&' + body + ';') : String.fromCharCode(code);
    } else if (body.startsWith('#')) {
      const code = parseInt(body.slice(1), 10);
      out += isNaN(code) ? ('&' + body + ';') : String.fromCharCode(code);
    } else {
      out += '&' + body + ';';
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
