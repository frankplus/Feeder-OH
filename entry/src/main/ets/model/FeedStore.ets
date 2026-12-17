// The data layer: the feeds, their articles and their read state in an RDB database (Feeder's own schema at a
// smaller scale), plus the fetching and parsing that fills it. Articles are stored with their whole HTML body, so
// the reader works offline; a sync only adds what is new and never loses an article's read state.
//
// Usage: FeedStore.getInstance(); EntryAbility awaits init(context) before the first page. Every method that
// touches storage or the network returns a Promise that rejects on failure; the screens catch it.
import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Feed } from './Feed';
import { FeedItem } from './FeedItem';
import { SearchResult } from './SearchResult';
import { FeedError, FeedErrorCode, isFeedContentType, ParsedArticle, ParsedFeed, parseFeed } from './FeedParser';
import { httpGet } from './Http';
import { looksLikeHtml } from './XmlDom';
import { scheduleSync } from './SyncScheduler';

const TAG = 'FeedStore';
const DB_NAME = 'Feeder.db';

const FEED_COLUMNS = 'id, url, title, tag, notify';
const ITEM_COLUMNS = 'id, feedId, guid, url, title, contentHtml, contentText, summary, image, author, ' +
  'datePublished, dateModified, tags, attachments, read, bookmarked, hasFeedImage';

export class FeedStore {
  private static instance: FeedStore | null = null;
  private store: relationalStore.RdbStore | null = null;

  static getInstance(): FeedStore {
    if (FeedStore.instance === null) {
      FeedStore.instance = new FeedStore();
    }
    return FeedStore.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.store !== null) {
      return;
    }
    try {
      const config: relationalStore.StoreConfig = { name: DB_NAME, securityLevel: relationalStore.SecurityLevel.S1 };
      const db = await relationalStore.getRdbStore(context, config);
      if (db.version < 1) {
        await db.executeSql('CREATE TABLE IF NOT EXISTS feeds(' +
          'id TEXT PRIMARY KEY, url TEXT NOT NULL, title TEXT NOT NULL DEFAULT \'\', ' +
          'tag TEXT NOT NULL DEFAULT \'\', notify INTEGER NOT NULL DEFAULT 0)');
        await db.executeSql('CREATE TABLE IF NOT EXISTS items(' +
          'id TEXT PRIMARY KEY, feedId TEXT NOT NULL, guid TEXT DEFAULT \'\', url TEXT DEFAULT \'\', ' +
          'title TEXT DEFAULT \'\', contentHtml TEXT DEFAULT \'\', contentText TEXT DEFAULT \'\', ' +
          'summary TEXT DEFAULT \'\', image TEXT DEFAULT \'\', author TEXT DEFAULT \'\', ' +
          'datePublished INTEGER DEFAULT 0, dateModified INTEGER DEFAULT 0, tags TEXT DEFAULT \'\', ' +
          'attachments TEXT DEFAULT \'\', read INTEGER DEFAULT 0, bookmarked INTEGER DEFAULT 0, ' +
          'hasFeedImage INTEGER DEFAULT 0)');
        await db.executeSql('CREATE INDEX IF NOT EXISTS items_feed ON items(feedId)');
        await db.executeSql('CREATE INDEX IF NOT EXISTS items_date ON items(datePublished)');
        db.version = 1;
      }
      this.store = db;
      scheduleSync();
    } catch (e) {
      hilog.error(0x0001, TAG, 'open failed: %{public}s', JSON.stringify(e));
      throw e as Error;
    }
  }

  private db(): relationalStore.RdbStore {
    if (this.store === null) {
      throw new Error('The feed database is not open');
    }
    return this.store;
  }

  // Feeds

  private static readFeed(rs: relationalStore.ResultSet): Feed {
    const f = new Feed();
    f.id = rs.getString(rs.getColumnIndex('id'));
    f.url = rs.getString(rs.getColumnIndex('url'));
    f.title = rs.getString(rs.getColumnIndex('title'));
    f.tag = rs.getString(rs.getColumnIndex('tag'));
    f.notify = rs.getLong(rs.getColumnIndex('notify')) === 1;
    return f;
  }

  async listFeeds(): Promise<Feed[]> {
    return this.queryFeeds('SELECT ' + FEED_COLUMNS + ' FROM feeds ORDER BY title COLLATE NOCASE ASC', []);
  }

  async listTags(): Promise<string[]> {
    const rs = await this.db().querySql('SELECT DISTINCT tag FROM feeds WHERE tag <> \'\' ORDER BY tag COLLATE NOCASE ASC');
    const out: string[] = [];
    try {
      while (rs.goToNextRow()) {
        out.push(rs.getString(0));
      }
    } finally {
      rs.close();
    }
    return out;
  }

  async feedsWithTag(tag: string): Promise<Feed[]> {
    return this.queryFeeds('SELECT ' + FEED_COLUMNS + ' FROM feeds WHERE tag = ? ORDER BY title COLLATE NOCASE ASC', [tag]);
  }

  private async queryFeeds(sql: string, args: relationalStore.ValueType[]): Promise<Feed[]> {
    const rs = await this.db().querySql(sql, args);
    const out: Feed[] = [];
    try {
      while (rs.goToNextRow()) {
        out.push(FeedStore.readFeed(rs));
      }
    } finally {
      rs.close();
    }
    return out;
  }

  async unreadByFeed(feedId: string): Promise<number> {
    return this.count('SELECT COUNT(*) FROM items WHERE read = 0 AND feedId = ?', [feedId]);
  }

  async unreadByTag(tag: string): Promise<number> {
    return this.count('SELECT COUNT(*) FROM items WHERE read = 0 AND feedId IN (SELECT id FROM feeds WHERE tag = ?)', [tag]);
  }

  async unreadTotal(): Promise<number> {
    return this.count('SELECT COUNT(*) FROM items WHERE read = 0', []);
  }

  private async count(sql: string, args: relationalStore.ValueType[]): Promise<number> {
    const rs = await this.db().querySql(sql, args);
    try {
      return rs.goToNextRow() ? rs.getLong(0) : 0;
    } finally {
      rs.close();
    }
  }

  // Articles

  private static readItem(rs: relationalStore.ResultSet): FeedItem {
    const it = new FeedItem();
    it.id = rs.getString(rs.getColumnIndex('id'));
    it.feedId = rs.getString(rs.getColumnIndex('feedId'));
    it.guid = rs.getString(rs.getColumnIndex('guid'));
    it.url = rs.getString(rs.getColumnIndex('url'));
    it.title = rs.getString(rs.getColumnIndex('title'));
    it.contentHtml = rs.getString(rs.getColumnIndex('contentHtml'));
    it.contentText = rs.getString(rs.getColumnIndex('contentText'));
    it.summary = rs.getString(rs.getColumnIndex('summary'));
    it.image = rs.getString(rs.getColumnIndex('image'));
    it.author = rs.getString(rs.getColumnIndex('author'));
    it.datePublished = rs.getLong(rs.getColumnIndex('datePublished'));
    it.dateModified = rs.getLong(rs.getColumnIndex('dateModified'));
    it.tags = rs.getString(rs.getColumnIndex('tags'));
    it.attachments = rs.getString(rs.getColumnIndex('attachments'));
    it.read = rs.getLong(rs.getColumnIndex('read')) === 1;
    it.bookmarked = rs.getLong(rs.getColumnIndex('bookmarked')) === 1;
    it.hasFeedImage = rs.getLong(rs.getColumnIndex('hasFeedImage')) === 1;
    return it;
  }

  async listItems(feedId: string, tag: string, onlyUnread: boolean, onlyRead: boolean): Promise<FeedItem[]> {
    const where: string[] = [];
    const args: relationalStore.ValueType[] = [];
    if (feedId !== '') {
      where.push('feedId = ?');
      args.push(feedId);
    } else if (tag !== '') {
      where.push('feedId IN (SELECT id FROM feeds WHERE tag = ?)');
      args.push(tag);
    }
    if (onlyUnread && !onlyRead) {
      where.push('read = 0');
    } else if (onlyRead && !onlyUnread) {
      where.push('read = 1');
    }
    const sql = 'SELECT ' + ITEM_COLUMNS + ' FROM items' +
      (where.length > 0 ? ' WHERE ' + where.join(' AND ') : '') +
      ' ORDER BY datePublished DESC, id ASC';
    const rs = await this.db().querySql(sql, args);
    const out: FeedItem[] = [];
    try {
      while (rs.goToNextRow()) {
        out.push(FeedStore.readItem(rs));
      }
    } finally {
      rs.close();
    }
    return out;
  }

  async getItem(id: string): Promise<FeedItem | null> {
    const rs = await this.db().querySql('SELECT ' + ITEM_COLUMNS + ' FROM items WHERE id = ?', [id]);
    try {
      return rs.goToNextRow() ? FeedStore.readItem(rs) : null;
    } finally {
      rs.close();
    }
  }

  async feedTitle(feedId: string): Promise<string> {
    const rs = await this.db().querySql('SELECT title FROM feeds WHERE id = ?', [feedId]);
    try {
      return rs.goToNextRow() ? rs.getString(0) : '';
    } finally {
      rs.close();
    }
  }

  async markRead(id: string, read: boolean): Promise<void> {
    await this.db().executeSql('UPDATE items SET read = ? WHERE id = ?', [read ? 1 : 0, id]);
  }

  async markAllRead(feedId: string, tag: string): Promise<void> {
    if (feedId !== '') {
      await this.db().executeSql('UPDATE items SET read = 1 WHERE feedId = ?', [feedId]);
    } else if (tag !== '') {
      await this.db().executeSql('UPDATE items SET read = 1 WHERE feedId IN (SELECT id FROM feeds WHERE tag = ?)', [tag]);
    } else {
      await this.db().executeSql('UPDATE items SET read = 1');
    }
  }

  // Fetching and parsing

  async searchFeed(url: string): Promise<SearchResult[]> {
    const trimmed = url.trim();
    if (trimmed === '' || (!trimmed.startsWith('http://') && !trimmed.startsWith('https://'))) {
      throw new FeedError(FeedErrorCode.InvalidUrl, 'Not a valid URL');
    }
    const res = await httpGet(trimmed);
    if (looksLikeHtml(res.body)) {
      return this.discoverFeeds(res.body, res.finalUrl);
    }
    if (!isFeedContentType(res.contentType) && !res.body.trimStart().startsWith('{')) {
      throw new FeedError(FeedErrorCode.UnsupportedContentType, 'Unsupported content type: ' + res.contentType);
    }
    const parsed = parseFeed(res.body, res.contentType, res.finalUrl);
    const one = new SearchResult();
    one.url = parsed.feedUrl === '' ? res.finalUrl : parsed.feedUrl;
    one.title = parsed.title;
    one.description = parsed.description;
    return [one];
  }

  /** The alternate feeds an HTML page links to (<link rel="alternate">), or a NoAlternateFeeds error. */
  private async discoverFeeds(html: string, base: string): Promise<SearchResult[]> {
    const out: SearchResult[] = [];
    const re = /<link\b[^>]*>/gi;
    let m = re.exec(html);
    while (m !== null) {
      const tag = m[0];
      const rel = attrOf(tag, 'rel');
      const type = attrOf(tag, 'type');
      const href = attrOf(tag, 'href');
      if (rel === 'alternate' && href !== '' && isFeedType(type)) {
        out.push(await this.parseOne(href, base));
      }
      m = re.exec(html);
    }
    if (out.length === 0) {
      throw new FeedError(FeedErrorCode.NoAlternateFeeds, 'No feeds in the page');
    }
    return out;
  }

  private async parseOne(href: string, base: string): Promise<SearchResult> {
    const url = resolveUrl(base, href);
    const res = await httpGet(url);
    const parsed = parseFeed(res.body, res.contentType, res.finalUrl);
    const one = new SearchResult();
    one.url = parsed.feedUrl === '' ? url : parsed.feedUrl;
    one.title = parsed.title;
    one.description = parsed.description;
    return one;
  }

  async addFeed(url: string, title: string, tag: string): Promise<Feed> {
    const trimmed = url.trim();
    const res = await httpGet(trimmed);
    const parsed = parseFeed(res.body, res.contentType, res.finalUrl);
    const feed = new Feed();
    feed.id = trimmed;
    feed.url = trimmed;
    feed.title = title.trim() === '' ? (parsed.title === '' ? trimmed : parsed.title) : title.trim();
    feed.tag = tag.trim();
    feed.notify = false;
    await this.upsertFeed(feed);
    await this.storeItems(feed, parsed);
    return feed;
  }

  private async upsertFeed(feed: Feed): Promise<void> {
    await this.db().executeSql(
      'INSERT INTO feeds(id, url, title, tag, notify) VALUES(?, ?, ?, ?, ?) ' +
      'ON CONFLICT(id) DO UPDATE SET url = excluded.url, title = excluded.title, ' +
      'tag = excluded.tag, notify = excluded.notify',
      [feed.id, feed.url, feed.title, feed.tag, feed.notify ? 1 : 0]);
  }

  private async storeItems(feed: Feed, parsed: ParsedFeed): Promise<number> {
    let added = 0;
    for (const a of parsed.items) {
      if (await this.storeItem(feed, a)) {
        added++;
      }
    }
    return added;
  }

  private async storeItem(feed: Feed, a: ParsedArticle): Promise<boolean> {
    const id = feed.id + '|' + (a.id === '' ? a.url : a.id);
    const rs = await this.db().querySql('SELECT 1 FROM items WHERE id = ?', [id]);
    let exists = false;
    try {
      exists = rs.goToNextRow();
    } finally {
      rs.close();
    }
    const values: relationalStore.ValuesBucket = {
      id: id,
      feedId: feed.id,
      guid: a.id,
      url: a.url,
      title: a.title,
      contentHtml: a.contentHtml,
      contentText: a.contentText,
      summary: a.summary,
      image: a.image,
      author: a.author,
      datePublished: a.datePublished,
      dateModified: a.dateModified,
      tags: JSON.stringify(a.tags),
      attachments: JSON.stringify(a.attachments),
      hasFeedImage: a.hasFeedImage ? 1 : 0
    };
    if (exists) {
      // Keep read and bookmarked as the user left them.
      await this.db().executeSql(
        'UPDATE items SET title = ?, url = ?, contentHtml = ?, contentText = ?, summary = ?, image = ?, ' +
        'author = ?, dateModified = ?, tags = ?, attachments = ?, hasFeedImage = ? WHERE id = ?',
        [a.title, a.url, a.contentHtml, a.contentText, a.summary, a.image, a.author, a.dateModified,
          JSON.stringify(a.tags), JSON.stringify(a.attachments), a.hasFeedImage ? 1 : 0, id]);
      return false;
    }
    values['read'] = 0;
    values['bookmarked'] = 0;
    await this.db().insert('items', values);
    return true;
  }

  async syncFeed(feedId: string): Promise<number> {
    const feeds = await this.queryFeeds('SELECT ' + FEED_COLUMNS + ' FROM feeds WHERE id = ?', [feedId]);
    if (feeds.length === 0) {
      return 0;
    }
    const feed = feeds[0];
    const res = await httpGet(feed.url);
    const parsed = parseFeed(res.body, res.contentType, res.finalUrl);
    return this.storeItems(feed, parsed);
  }

  async syncAll(): Promise<number> {
    const feeds = await this.listFeeds();
    let ok = 0;
    for (const feed of feeds) {
      try {
        const res = await httpGet(feed.url);
        const parsed = parseFeed(res.body, res.contentType, res.finalUrl);
        await this.storeItems(feed, parsed);
        ok++;
      } catch (e) {
        hilog.warn(0x0001, TAG, 'sync failed: %{public}s', JSON.stringify(e));
      }
    }
    hilog.info(0x0001, TAG, 'sync finished: %{public}d feeds', ok);
    return ok;
  }
}

function attrOf(tag: string, name: string): string {
  const re = new RegExp('\\b' + name + '\\s*=\\s*("([^"]*)"|\'([^\']*)\'|([^\\s>]+))', 'i');
  const m = re.exec(tag);
  if (m === null) {
    return '';
  }
  return m[2] ?? m[3] ?? m[4] ?? '';
}

function isFeedType(type: string): boolean {
  const t = type.toLowerCase();
  return t.indexOf('rss') >= 0 || t.indexOf('atom') >= 0 || t.indexOf('json') >= 0 || t.indexOf('xml') >= 0;
}

function resolveUrl(base: string, link: string): string {
  if (link.startsWith('http://') || link.startsWith('https://')) {
    return link;
  }
  const i = base.indexOf('://');
  if (i < 0) {
    return link;
  }
  const schemeEnd = i + 3;
  const slash = base.indexOf('/', schemeEnd);
  const origin = slash < 0 ? base : base.slice(0, slash);
  if (link.startsWith('/')) {
    return origin + link;
  }
  const lastSlash = base.lastIndexOf('/');
  const dir = lastSlash >= schemeEnd ? base.slice(0, lastSlash + 1) : origin + '/';
  return dir + link;
}
