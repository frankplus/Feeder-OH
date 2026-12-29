// The data layer: the feeds, their articles and their read state in an RDB database (Feeder's own schema at a
// smaller scale), plus the fetching and parsing that fills it. Articles are stored with their whole HTML body, so
// the reader works offline; a sync only adds what is new and never loses an article's read state.
//
// Usage: FeedStore.getInstance(); EntryAbility awaits init(context) before the first page. Every method that
// touches storage or the network returns a Promise that rejects on failure; the screens catch it.
import { preferences, relationalStore } from '@kit.ArkData';
import { fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Feed } from './Feed';
import { FeedItem } from './FeedItem';
import { SearchResult } from './SearchResult';
import { FeedError, FeedErrorCode, isFeedContentType, ParsedArticle, ParsedFeed, parseFeed } from './FeedParser';
import { htmlToText, previewText } from './FeedText';
import { httpGet } from './Http';
import { looksLikeHtml } from './XmlDom';
import { OpmlFeed, ParsedOpml, parseOpml, writeOpml } from './Opml';
import { scheduleSync } from './SyncScheduler';
import { notificationsEnabled, NotifyItem, publishArticleNotification } from './Notifications';
import { sharedPreferences } from './Prefs';
import { SettingsStore, SORT_OLDEST_FIRST } from './SettingsStore';
import { matchesAny } from './Glob';

const TAG = 'FeedStore';
const DB_NAME = 'Feeder.db';
const BLOCKLIST_KEY = 'blocklist';
const EXPORT_FILE = 'feeder-export.opml';

const FEED_COLUMNS = 'id, url, title, tag, notify, openArticlesWith, fetchOgImages, alternateId, blockRules, allowRules';
const ITEM_COLUMNS = 'id, feedId, guid, url, title, contentHtml, contentText, summary, image, author, ' +
  'datePublished, dateModified, tags, attachments, read, bookmarked, hasFeedImage';

export class FeedStore {
  private static instance: FeedStore | null = null;
  private store: relationalStore.RdbStore | null = null;
  private context: common.Context | null = null;
  private settings: preferences.Preferences | null = null;
  private exportQueue: Promise<void> = Promise.resolve();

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
    this.context = context;
    try {
      const config: relationalStore.StoreConfig = { name: DB_NAME, securityLevel: relationalStore.SecurityLevel.S1 };
      const db = await relationalStore.getRdbStore(context, config);
      if (db.version < 2) {
        await db.executeSql('CREATE TABLE IF NOT EXISTS feeds(' +
          'id TEXT PRIMARY KEY, url TEXT NOT NULL, title TEXT NOT NULL DEFAULT \'\', ' +
          'tag TEXT NOT NULL DEFAULT \'\', notify INTEGER NOT NULL DEFAULT 0, ' +
          'openArticlesWith TEXT NOT NULL DEFAULT \'\', fetchOgImages INTEGER NOT NULL DEFAULT 0, ' +
          'alternateId INTEGER NOT NULL DEFAULT 0, blockRules TEXT NOT NULL DEFAULT \'\', ' +
          'allowRules TEXT NOT NULL DEFAULT \'\')');
        await db.executeSql('CREATE TABLE IF NOT EXISTS items(' +
          'id TEXT PRIMARY KEY, feedId TEXT NOT NULL, guid TEXT DEFAULT \'\', url TEXT DEFAULT \'\', ' +
          'title TEXT DEFAULT \'\', contentHtml TEXT DEFAULT \'\', contentText TEXT DEFAULT \'\', ' +
          'summary TEXT DEFAULT \'\', image TEXT DEFAULT \'\', author TEXT DEFAULT \'\', ' +
          'datePublished INTEGER DEFAULT 0, dateModified INTEGER DEFAULT 0, tags TEXT DEFAULT \'\', ' +
          'attachments TEXT DEFAULT \'\', read INTEGER DEFAULT 0, bookmarked INTEGER DEFAULT 0, ' +
          'hasFeedImage INTEGER DEFAULT 0, blocked INTEGER NOT NULL DEFAULT 0, ' +
          'notified INTEGER NOT NULL DEFAULT 0)');
        await db.executeSql('CREATE INDEX IF NOT EXISTS items_feed ON items(feedId)');
        await db.executeSql('CREATE INDEX IF NOT EXISTS items_date ON items(datePublished)');
        // A database from an earlier build keeps its rows: add the per-feed option columns it lacks.
        await this.addFeedColumns(db);
        db.version = 2;
      }
      if (db.version < 3) {
        // The blocklist marks an article hidden instead of deleting it, as the original does.
        await this.addItemColumns(db);
        db.version = 3;
      }
      if (db.version < 4) {
        // The notified flag keeps an article from being announced twice (the original's notified column).
        await this.addItemNotifyColumn(db);
        db.version = 4;
      }
      if (db.version < 5) {
        // Earlier builds stored the summaries as the feed's HTML.
        await this.cleanSummaries(db);
        db.version = 5;
      }
      this.store = db;
      // The reading settings live in the same preferences file as the blocklist; open them before the first page.
      SettingsStore.getInstance().init(context);
      scheduleSync();
    } catch (e) {
      hilog.error(0x0001, TAG, 'open failed: %{public}s', JSON.stringify(e));
      throw e as Error;
    }
  }

  /** Rewrites the stored summaries that hold markup, or nothing, as the plain previews the parser now gives. */
  private async cleanSummaries(db: relationalStore.RdbStore): Promise<void> {
    const ids: string[] = [];
    const previews: string[] = [];
    const rs = await db.querySql('SELECT id, summary, contentHtml, contentText FROM items ' +
      'WHERE summary = \'\' OR summary LIKE \'%<%\' OR summary LIKE \'%&%\'');
    try {
      while (rs.goToNextRow()) {
        const html = rs.getString(2);
        ids.push(rs.getString(0));
        previews.push(previewText(rs.getString(1), html === '' ? rs.getString(3) : htmlToText(html)));
      }
    } finally {
      rs.close();
    }
    db.beginTransaction();
    try {
      for (let i = 0; i < ids.length; i++) {
        await db.executeSql('UPDATE items SET summary = ? WHERE id = ?', [previews[i], ids[i]]);
      }
      db.commit();
    } catch (e) {
      db.rollBack();
      throw e as Error;
    }
  }

  /** Adds a per-feed option column that an earlier database lacks; a column that is already there is left alone. */
  private async addFeedColumns(db: relationalStore.RdbStore): Promise<void> {
    const columns: string[] = [
      'openArticlesWith TEXT NOT NULL DEFAULT \'\'',
      'fetchOgImages INTEGER NOT NULL DEFAULT 0',
      'alternateId INTEGER NOT NULL DEFAULT 0',
      'blockRules TEXT NOT NULL DEFAULT \'\'',
      'allowRules TEXT NOT NULL DEFAULT \'\''
    ];
    for (const c of columns) {
      try {
        await db.executeSql('ALTER TABLE feeds ADD COLUMN ' + c);
      } catch (e) {
        // Already present in a database this build created.
      }
    }
  }

  /** Adds the blocklist column an earlier database lacks; a column that is already there is left alone. */
  private async addItemColumns(db: relationalStore.RdbStore): Promise<void> {
    try {
      await db.executeSql('ALTER TABLE items ADD COLUMN blocked INTEGER NOT NULL DEFAULT 0');
    } catch (e) {
      // Already present in a database this build created.
    }
  }

  /** Adds the notified column an earlier database lacks; a column that is already there is left alone. */
  private async addItemNotifyColumn(db: relationalStore.RdbStore): Promise<void> {
    try {
      await db.executeSql('ALTER TABLE items ADD COLUMN notified INTEGER NOT NULL DEFAULT 0');
    } catch (e) {
      // Already present in a database this build created.
    }
  }

  private db(): relationalStore.RdbStore {
    if (this.store === null) {
      throw new Error('The feed database is not open');
    }
    return this.store;
  }

  private ctx(): common.Context {
    if (this.context === null) {
      throw new Error('The feed store is not open');
    }
    return this.context;
  }

  /** The one preferences file this store keeps (the imported blocklist), opened once and shared. */
  private prefs(): preferences.Preferences {
    if (this.settings === null) {
      this.settings = sharedPreferences(this.ctx());
    }
    return this.settings;
  }

  // Feeds

  private static readFeed(rs: relationalStore.ResultSet): Feed {
    const f = new Feed();
    f.id = rs.getString(rs.getColumnIndex('id'));
    f.url = rs.getString(rs.getColumnIndex('url'));
    f.title = rs.getString(rs.getColumnIndex('title'));
    f.tag = rs.getString(rs.getColumnIndex('tag'));
    f.notify = rs.getLong(rs.getColumnIndex('notify')) === 1;
    f.openArticlesWith = rs.getString(rs.getColumnIndex('openArticlesWith'));
    f.fetchOgImages = rs.getLong(rs.getColumnIndex('fetchOgImages')) === 1;
    f.alternateId = rs.getLong(rs.getColumnIndex('alternateId')) === 1;
    f.blockRules = rs.getString(rs.getColumnIndex('blockRules'));
    f.allowRules = rs.getString(rs.getColumnIndex('allowRules'));
    return f;
  }

  async getFeed(feedId: string): Promise<Feed | null> {
    const feeds = await this.queryFeeds('SELECT ' + FEED_COLUMNS + ' FROM feeds WHERE id = ?', [feedId]);
    return feeds.length > 0 ? feeds[0] : null;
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
    return this.count('SELECT COUNT(*) FROM items WHERE read = 0 AND blocked = 0 AND feedId = ?', [feedId]);
  }

  async unreadByTag(tag: string): Promise<number> {
    return this.count('SELECT COUNT(*) FROM items WHERE read = 0 AND blocked = 0 AND feedId IN (SELECT id FROM feeds WHERE tag = ?)', [tag]);
  }

  async unreadTotal(): Promise<number> {
    return this.count('SELECT COUNT(*) FROM items WHERE read = 0 AND blocked = 0', []);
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

  async listItems(feedId: string, tag: string, onlyUnread: boolean, onlyRead: boolean, onlySaved: boolean): Promise<FeedItem[]> {
    const where: string[] = [];
    const args: relationalStore.ValueType[] = [];
    if (feedId !== '') {
      where.push('feedId = ?');
      args.push(feedId);
    } else if (tag !== '') {
      where.push('feedId IN (SELECT id FROM feeds WHERE tag = ?)');
      args.push(tag);
    }
    if (onlySaved) {
      where.push('bookmarked = 1');
    }
    if (onlyUnread && !onlyRead) {
      where.push('read = 0');
    } else if (onlyRead && !onlyUnread) {
      where.push('read = 1');
    }
    where.push('blocked = 0');
    const order: string = SettingsStore.getInstance().get().sort === SORT_OLDEST_FIRST
      ? ' ORDER BY datePublished ASC, id ASC'
      : ' ORDER BY datePublished DESC, id ASC';
    const sql = 'SELECT ' + ITEM_COLUMNS + ' FROM items' +
      (where.length > 0 ? ' WHERE ' + where.join(' AND ') : '') + order;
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
    // Reading an article also settles its notification, as the original does (markAsRead sets read_time and notified).
    if (read) {
      await this.db().executeSql('UPDATE items SET read = 1, notified = 1 WHERE id = ?', [id]);
    } else {
      await this.db().executeSql('UPDATE items SET read = 0 WHERE id = ?', [id]);
    }
  }

  async markAllRead(feedId: string, tag: string): Promise<void> {
    if (feedId !== '') {
      await this.db().executeSql('UPDATE items SET read = 1, notified = 1 WHERE feedId = ?', [feedId]);
    } else if (tag !== '') {
      await this.db().executeSql('UPDATE items SET read = 1, notified = 1 WHERE feedId IN (SELECT id FROM feeds WHERE tag = ?)', [tag]);
    } else {
      await this.db().executeSql('UPDATE items SET read = 1, notified = 1');
    }
  }

  /** Saves an article for later, or stops saving it. A sync keeps the flag either way. */
  async setBookmarked(id: string, bookmarked: boolean): Promise<void> {
    await this.db().executeSql('UPDATE items SET bookmarked = ? WHERE id = ?', [bookmarked ? 1 : 0, id]);
  }

  /** The saved articles, newest first: the drawer's Saved articles screen. */
  async listSavedItems(): Promise<FeedItem[]> {
    return this.listItems('', '', false, false, true);
  }

  /** How many articles are saved. */
  async savedCount(): Promise<number> {
    return this.count('SELECT COUNT(*) FROM items WHERE bookmarked = 1', []);
  }

  // New-article notifications

  /** Turns one feed's new-article notifications on or off (the original's FeedDao.setNotify). */
  async setFeedNotify(feedId: string, notify: boolean): Promise<void> {
    await this.db().executeSql('UPDATE feeds SET notify = ? WHERE id = ?', [notify ? 1 : 0, feedId]);
  }

  /** The feeds the user asked to be notified about (the original's loadFeedIdsToNotify). */
  private async feedsToNotify(): Promise<Feed[]> {
    return this.queryFeeds('SELECT ' + FEED_COLUMNS + ' FROM feeds WHERE notify = 1', []);
  }

  /** The unread articles of those feeds that have not been notified yet (the original's loadItemsToNotify). */
  private async itemsToNotify(feeds: Feed[]): Promise<NotifyItem[]> {
    if (feeds.length === 0) {
      return [];
    }
    const titles = new Map<string, string>();
    const ids: string[] = [];
    for (const f of feeds) {
      ids.push(f.id);
      titles.set(f.id, f.title);
    }
    const placeholders: string = ids.map(() => '?').join(', ');
    const rs = await this.db().querySql(
      'SELECT id, title, url, feedId FROM items WHERE feedId IN (' + placeholders + ') ' +
      'AND notified = 0 AND read = 0 AND blocked = 0 ORDER BY datePublished DESC',
      ids);
    const out: NotifyItem[] = [];
    try {
      while (rs.goToNextRow()) {
        const feedId: string = rs.getString(rs.getColumnIndex('feedId'));
        out.push({
          id: rs.getString(rs.getColumnIndex('id')),
          title: rs.getString(rs.getColumnIndex('title')),
          url: rs.getString(rs.getColumnIndex('url')),
          feedId: feedId,
          feedTitle: titles.get(feedId) ?? ''
        });
      }
    } finally {
      rs.close();
    }
    return out;
  }

  private async markNotified(ids: string[]): Promise<void> {
    for (const id of ids) {
      await this.db().executeSql('UPDATE items SET notified = 1 WHERE id = ?', [id]);
    }
  }

  /**
   * After a sync, posts a notification for every unread, not-yet-notified article of the feeds the user asked
   * to be notified about, then marks them notified so the next sync does not repeat them (the original's
   * notify() at the end of RssSyncJob). Does nothing when notifications are not enabled.
   */
  async notifyNewArticles(): Promise<number> {
    if (!notificationsEnabled()) {
      hilog.info(0x0001, TAG, 'notify skipped: notifications are disabled');
      return 0;
    }
    const feeds: Feed[] = await this.feedsToNotify();
    const items: NotifyItem[] = await this.itemsToNotify(feeds);
    if (items.length === 0) {
      return 0;
    }
    let posted: number = 0;
    for (const item of items) {
      try {
        await publishArticleNotification(item);
        posted++;
      } catch (e) {
        hilog.warn(0x0001, TAG, 'publish failed: %{public}s', JSON.stringify(e));
      }
    }
    await this.markNotified(items.map((i: NotifyItem) => i.id));
    hilog.info(0x0001, TAG, 'notified %{public}d new articles', posted);
    return posted;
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

  private static feedValues(feed: Feed): relationalStore.ValueType[] {
    return [
      feed.id, feed.url, feed.title, feed.tag, feed.notify ? 1 : 0,
      feed.openArticlesWith, feed.fetchOgImages ? 1 : 0, feed.alternateId ? 1 : 0,
      feed.blockRules, feed.allowRules
    ];
  }

  private async upsertFeed(feed: Feed): Promise<void> {
    await this.db().executeSql(
      'INSERT INTO feeds(id, url, title, tag, notify, openArticlesWith, fetchOgImages, alternateId, blockRules, allowRules) ' +
      'VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?) ' +
      'ON CONFLICT(id) DO UPDATE SET url = excluded.url, title = excluded.title, tag = excluded.tag, ' +
      'notify = excluded.notify, openArticlesWith = excluded.openArticlesWith, ' +
      'fetchOgImages = excluded.fetchOgImages, alternateId = excluded.alternateId, ' +
      'blockRules = excluded.blockRules, allowRules = excluded.allowRules',
      FeedStore.feedValues(feed));
  }

  /** Saves a feed the user edited: its URL, title, tag and per-feed options. */
  async updateFeed(feed: Feed): Promise<void> {
    await this.upsertFeed(feed);
  }

  /** Removes a feed and every article of it. */
  async deleteFeed(feedId: string): Promise<void> {
    await this.db().executeSql('DELETE FROM items WHERE feedId = ?', [feedId]);
    await this.db().executeSql('DELETE FROM feeds WHERE id = ?', [feedId]);
  }

  private async storeItems(feed: Feed, parsed: ParsedFeed): Promise<number> {
    let added = 0;
    for (const a of parsed.items) {
      if (await this.storeItem(feed, a)) {
        added++;
      }
    }
    await this.pruneFeed(feed.id);
    return added;
  }

  /** Keeps only the newest items a feed may hold (the max-items setting), never dropping a saved article. */
  private async pruneFeed(feedId: string): Promise<void> {
    const max: number = SettingsStore.getInstance().get().maxItemCountPerFeed;
    if (max <= 0) {
      return;
    }
    try {
      await this.db().executeSql(
        'DELETE FROM items WHERE feedId = ? AND bookmarked = 0 AND id NOT IN ' +
        '(SELECT id FROM items WHERE feedId = ? ORDER BY datePublished DESC LIMIT ?)',
        [feedId, feedId, max]);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'prune failed: %{public}s', JSON.stringify(e));
    }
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
      hasFeedImage: a.hasFeedImage ? 1 : 0,
      blocked: this.isBlocked(a.title, a.summary, a.url) ? 1 : 0
    };
    if (exists) {
      // Keep read and bookmarked as the user left them.
      await this.db().executeSql(
        'UPDATE items SET title = ?, url = ?, contentHtml = ?, contentText = ?, summary = ?, image = ?, ' +
        'author = ?, dateModified = ?, tags = ?, attachments = ?, hasFeedImage = ?, blocked = ? WHERE id = ?',
        [a.title, a.url, a.contentHtml, a.contentText, a.summary, a.image, a.author, a.dateModified,
          JSON.stringify(a.tags), JSON.stringify(a.attachments), a.hasFeedImage ? 1 : 0,
          this.isBlocked(a.title, a.summary, a.url) ? 1 : 0, id]);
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
    try {
      await this.notifyNewArticles();
    } catch (e) {
      hilog.warn(0x0001, TAG, 'notify failed: %{public}s', JSON.stringify(e));
    }
    return ok;
  }

  // Blocklist

  private loadBlocklist(): string[] {
    try {
      const raw: string = this.prefs().getSync(BLOCKLIST_KEY, '[]') as string;
      const parsed: Object = JSON.parse(raw) as Object;
      return Array.isArray(parsed) ? (parsed as string[]) : [];
    } catch (e) {
      hilog.warn(0x0001, TAG, 'blocklist read failed: %{public}s', JSON.stringify(e));
      return [];
    }
  }

  /** The blocklist patterns, sorted, as the Settings screen shows them. */
  async blocklist(): Promise<string[]> {
    return this.loadBlocklist().slice().sort();
  }

  /** Adds a blocklist pattern and re-applies the blocklist to every article. */
  async addBlocklistRule(pattern: string): Promise<void> {
    const trimmed: string = pattern.trim();
    if (trimmed === '') {
      return;
    }
    const merged: string[] = this.loadBlocklist();
    if (merged.indexOf(trimmed) < 0) {
      merged.push(trimmed);
    }
    await this.writeBlocklist(merged);
    await this.applyBlocklist();
  }

  /** Removes a blocklist pattern and re-applies the blocklist to every article. */
  async removeBlocklistRule(pattern: string): Promise<void> {
    const kept: string[] = this.loadBlocklist().filter((p: string) => p !== pattern);
    await this.writeBlocklist(kept);
    await this.applyBlocklist();
  }

  private async writeBlocklist(patterns: string[]): Promise<void> {
    try {
      this.prefs().putSync(BLOCKLIST_KEY, JSON.stringify(patterns));
      await this.prefs().flush();
    } catch (e) {
      hilog.warn(0x0001, TAG, 'blocklist save failed: %{public}s', JSON.stringify(e));
    }
  }

  /** Whether an article is hidden by the blocklist: its title always, its summary and link when the settings say so. */
  private isBlocked(title: string, summary: string, url: string): boolean {
    const patterns: string[] = this.loadBlocklist();
    if (patterns.length === 0) {
      return false;
    }
    if (matchesAny(patterns, title)) {
      return true;
    }
    const s = SettingsStore.getInstance().get();
    if (s.blocklistApplyToSummaries && matchesAny(patterns, summary)) {
      return true;
    }
    if (s.blocklistApplyToLinks && matchesAny(patterns, url)) {
      return true;
    }
    return false;
  }

  /** Re-marks every article against the blocklist, as the original's BlocklistUpdateJob does. */
  async applyBlocklist(): Promise<void> {
    const patterns: string[] = this.loadBlocklist();
    const s = SettingsStore.getInstance().get();
    const rs = await this.db().querySql('SELECT id, title, summary, url FROM items');
    const ids: string[] = [];
    const blocked: number[] = [];
    try {
      while (rs.goToNextRow()) {
        const title: string = rs.getString(rs.getColumnIndex('title'));
        const summary: string = rs.getString(rs.getColumnIndex('summary'));
        const url: string = rs.getString(rs.getColumnIndex('url'));
        let hidden: boolean = patterns.length > 0 && matchesAny(patterns, title);
        if (!hidden && patterns.length > 0 && s.blocklistApplyToSummaries && matchesAny(patterns, summary)) {
          hidden = true;
        }
        if (!hidden && patterns.length > 0 && s.blocklistApplyToLinks && matchesAny(patterns, url)) {
          hidden = true;
        }
        ids.push(rs.getString(rs.getColumnIndex('id')));
        blocked.push(hidden ? 1 : 0);
      }
    } finally {
      rs.close();
    }
    for (let i = 0; i < ids.length; i++) {
      await this.db().executeSql('UPDATE items SET blocked = ? WHERE id = ?', [blocked[i], ids[i]]);
    }
  }

  private async saveBlocklist(patterns: string[]): Promise<void> {
    if (patterns.length === 0) {
      return;
    }
    try {
      const merged: string[] = this.loadBlocklist();
      for (const p of patterns) {
        if (p.trim() !== '' && merged.indexOf(p) < 0) {
          merged.push(p);
        }
      }
      this.prefs().putSync(BLOCKLIST_KEY, JSON.stringify(merged));
      await this.prefs().flush();
    } catch (e) {
      hilog.warn(0x0001, TAG, 'blocklist save failed: %{public}s', JSON.stringify(e));
    }
  }

  /** Fetches an OPML document from a URL and returns its text. A URL that is not a URL, or a page that is not a
   *  feed document, rejects with the parser's typed error. */
  async fetchOpml(url: string): Promise<string> {
    const trimmed: string = url.trim();
    if (trimmed === '' || (!trimmed.startsWith('http://') && !trimmed.startsWith('https://'))) {
      throw new FeedError(FeedErrorCode.InvalidUrl, 'Not a valid URL');
    }
    const res = await httpGet(trimmed);
    if (looksLikeHtml(res.body)) {
      throw new FeedError(FeedErrorCode.InvalidUrl, 'Not an OPML document');
    }
    return res.body;
  }

  /** The whole subscription list as OPML 1.1, feeds grouped under their tags, each with its per-feed options. */
  async exportOpml(): Promise<string> {
    const feeds: Feed[] = await this.listFeeds();
    const opmlFeeds: OpmlFeed[] = [];
    for (const f of feeds) {
      opmlFeeds.push({
        url: f.url, title: f.title, tag: f.tag, notify: f.notify,
        openArticlesWith: f.openArticlesWith, fetchOgImages: f.fetchOgImages,
        alternateId: f.alternateId, blockRules: f.blockRules, allowRules: f.allowRules
      });
    }
    return writeOpml(opmlFeeds, SettingsStore.getInstance().opmlSettings(), this.loadBlocklist());
  }

  /** Writes the subscription list as OPML 1.1 to a file in the app's own storage and returns its path. */
  async exportOpmlToFile(): Promise<string> {
    const xml: string = await this.exportOpml();
    // Each export truncates the same file. Let later writes proceed even if this one fails.
    const result: Promise<string> = this.exportQueue.then(() => this.writeOpmlFile(xml));
    this.exportQueue = result.then(() => {}, () => {});
    return result;
  }

  private async writeOpmlFile(xml: string): Promise<string> {
    const path: string = this.ctx().filesDir + '/' + EXPORT_FILE;
    const file: fs.File = await fs.open(path, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
    try {
      await fs.write(file.fd, xml);
    } finally {
      await fs.close(file);
    }
    hilog.info(0x0001, TAG, 'exported OPML to %{public}s', path);
    return path;
  }

  /** Parses an OPML 1.1 document and saves every feed in it, with its tag and per-feed options. */
  async importOpml(xml: string): Promise<number> {
    const parsed: ParsedOpml = parseOpml(xml);
    for (const f of parsed.feeds) {
      const feed = new Feed();
      feed.id = f.url;
      feed.url = f.url;
      feed.title = f.title === '' ? f.url : f.title;
      feed.tag = f.tag;
      feed.notify = f.notify;
      feed.openArticlesWith = f.openArticlesWith;
      feed.fetchOgImages = f.fetchOgImages;
      feed.alternateId = f.alternateId;
      feed.blockRules = f.blockRules;
      feed.allowRules = f.allowRules;
      await this.upsertFeed(feed);
    }
    await this.saveBlocklist(parsed.blocklist);
    SettingsStore.getInstance().applyOpmlSettings(parsed.settings);
    await this.applyBlocklist();
    hilog.info(0x0001, TAG, 'imported OPML with %{public}d feeds', parsed.feeds.length);
    return parsed.feeds.length;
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
