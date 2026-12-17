// Screen "FeedList": Feeder's home. The articles of the selected feed, tag or the saved ones as cards; the
// navigation drawer of all feeds, saved articles, tags and feeds with their unread counts; the bar's search,
// filter and overflow; mark all as read. How the list looks follows the reading settings (card style, thumbnails,
// max lines, titles only, reading time, paging), and scrolling can mark the items above as read.
import { common, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { connection } from '@kit.NetworkKit';
import { AppColors, Size, Space, Type } from '../theme/Theme';
import { AppBar, BottomSheet, ChoiceRow, ContentDialog, DataRow, DrawerItem, Fab, Icons, IconButton, NavDrawer, PrimaryButton, Snackbar } from '../kit/Kit';
import { FeedStore } from '../model/FeedStore';
import { Feed } from '../model/Feed';
import { FeedItem } from '../model/FeedItem';
import { feedDate } from '../model/Format';
import { readingTimeText } from '../model/ReadingTime';
import {
  FeederSettings, SettingsStore, FEED_ITEM_STYLE_CARD, ITEM_OPENER_BROWSER, ITEM_OPENER_CUSTOM_TAB, ITEM_OPENER_READER
} from '../model/SettingsStore';
import { HomeShown } from '../common/BackBridge';
import { ArticleCard } from '../components/feedlist/ArticleCard';
import { EmptyFeedState } from '../components/feedlist/EmptyFeedState';

const TAG = 'FeedList';

@ComponentV2
export struct FeedListPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local feeds: Feed[] = [];
  @Local tags: string[] = [];
  @Local items: FeedItem[] = [];
  @Local drawerItems: DrawerItem[] = [];
  @Local title: ResourceStr = $r('app.string.all_feeds');
  @Local currentDrawerId: string = 'drawer_all';
  @Local onlyUnread: boolean = true;
  @Local onlyRead: boolean = true;
  @Local onlySaved: boolean = false;
  @Local drawerShown: boolean = false;
  @Local menuShown: boolean = false;
  @Local filterShown: boolean = false;
  @Local refreshing: boolean = false;
  @Local loadFailed: boolean = false;
  @Local editPickShown: boolean = false;
  @Local editPickFeeds: Feed[] = [];
  @Local deleteShown: boolean = false;
  @Local deleteFeeds: Feed[] = [];
  @Local deleteChecked: boolean[] = [];
  @Local exportedShown: boolean = false;
  @Local settings: FeederSettings = new FeederSettings();
  private scopeFeedId: string = '';
  private scopeTag: string = '';
  private scopeSaved: boolean = false;
  private onWifi: boolean = true;
  private feedNames: Map<string, string> = new Map<string, string>();
  private allFeedsName: string = '';
  private savedName: string = '';
  private store: FeedStore = FeedStore.getInstance();
  private settingsStore: SettingsStore = SettingsStore.getInstance();

  aboutToAppear(): void {
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.allFeedsName = ctx.resourceManager.getStringByNameSync('all_feeds');
      this.savedName = ctx.resourceManager.getStringByNameSync('saved_articles');
    } catch (e) {
      hilog.error(0x0001, TAG, 'resource lookup failed: %{public}s', JSON.stringify(e));
    }
    HomeShown.set(() => {
      this.reload();
    });
    this.reload();
  }

  aboutToDisappear(): void {
    HomeShown.set(null);
  }

  /** Whether the default network is Wi-Fi: the images load only on Wi-Fi when the setting says so. */
  private checkWifi(): boolean {
    try {
      const caps = connection.getNetCapabilitiesSync(connection.getDefaultNetSync());
      const bearers = caps.bearerTypes;
      for (let i = 0; i < bearers.length; i++) {
        if (bearers[i] === connection.NetBearType.BEARER_WIFI) {
          return true;
        }
      }
      return false;
    } catch (e) {
      // No permission or no network: do not hide the images over a check that failed.
      return true;
    }
  }

  private showThumbnails(): boolean {
    if (!this.settings.showThumbnails) {
      return false;
    }
    if (this.settings.loadImageOnlyOnWifi && !this.onWifi) {
      return false;
    }
    return true;
  }

  private async reload(): Promise<void> {
    try {
      this.settings = this.settingsStore.get();
      this.onWifi = this.checkWifi();
      this.feeds = await this.store.listFeeds();
      this.tags = await this.store.listTags();
      const total = await this.store.unreadTotal();
      this.feedNames.clear();
      for (const f of this.feeds) {
        this.feedNames.set(f.id, f.title);
      }
      await this.buildDrawer(total);
      const saved = this.scopeSaved || this.onlySaved;
      this.items = await this.store.listItems(this.scopeFeedId, this.scopeTag, this.onlyUnread, this.onlyRead, saved);
      this.loadFailed = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'reload failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  private label(name: string, count: number): ResourceStr {
    return count > 0 ? $r('app.string.drawer_item_count', name, count) : name;
  }

  private async buildDrawer(total: number): Promise<void> {
    const items: DrawerItem[] = [];
    items.push({
      id: 'drawer_all',
      label: this.label(this.allFeedsName === '' ? 'All feeds' : this.allFeedsName, total)
    });
    const savedCount = await this.store.savedCount();
    items.push({
      id: 'drawer_saved',
      label: this.label(this.savedName === '' ? 'Saved articles' : this.savedName, savedCount),
      symbol: Icons.bookmark
    });
    let ti = 0;
    for (const tag of this.tags) {
      const n = await this.store.unreadByTag(tag);
      items.push({ id: 'drawer_tag_' + ti, label: this.label(tag, n) });
      ti++;
    }
    let fi = 0;
    for (const feed of this.feeds) {
      const n = await this.store.unreadByFeed(feed.id);
      items.push({ id: 'drawer_feed_' + fi, label: this.label(feed.title, n), symbol: Icons.listView });
      fi++;
    }
    items.push({ id: 'drawer_settings', label: $r('app.string.title_Settings'), symbol: Icons.settings, divider: true });
    this.drawerItems = items;
  }

  private pick(id: string): void {
    if (id === 'drawer_settings') {
      this.pushSettings();
      return;
    }
    this.scopeFeedId = '';
    this.scopeTag = '';
    this.scopeSaved = false;
    if (id === 'drawer_all') {
      this.title = $r('app.string.all_feeds');
    } else if (id === 'drawer_saved') {
      this.scopeSaved = true;
      this.title = $r('app.string.saved_articles');
    } else if (id.startsWith('drawer_tag_')) {
      const tag = this.tagAt(Number(id.substring('drawer_tag_'.length)));
      this.scopeTag = tag;
      this.title = tag;
    } else if (id.startsWith('drawer_feed_')) {
      const feed = this.feedAt(Number(id.substring('drawer_feed_'.length)));
      this.scopeFeedId = feed === null ? '' : feed.id;
      this.title = feed === null ? $r('app.string.all_feeds') : feed.title;
    }
    this.currentDrawerId = id;
    this.reload();
  }

  private pushSettings(): void {
    this.drawerShown = false;
    this.pathStack.pushPathByName('Settings', '');
  }

  private tagAt(index: number): string {
    return index >= 0 && index < this.tags.length ? this.tags[index] : '';
  }

  private feedAt(index: number): Feed | null {
    return index >= 0 && index < this.feeds.length ? this.feeds[index] : null;
  }

  private nameOf(feedId: string): string {
    const n = this.feedNames.get(feedId);
    return n === undefined ? '' : n;
  }

  private async markAllRead(): Promise<void> {
    try {
      await this.store.markAllRead(this.scopeFeedId, this.scopeTag);
      await this.reload();
    } catch (e) {
      hilog.error(0x0001, TAG, 'mark all read failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  private async markRead(id: string): Promise<void> {
    try {
      await this.store.markRead(id, true);
      await this.reload();
    } catch (e) {
      hilog.error(0x0001, TAG, 'mark read failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  /** Marks every article above the first visible row as read; the list keeps its position. */
  private markAboveRead(start: number): void {
    for (let i = 0; i < start && i < this.items.length; i++) {
      const item = this.items[i];
      if (!item.read) {
        item.read = true;
        this.store.markRead(item.id, true).catch((e: Error) => {
          hilog.warn(0x0001, TAG, 'mark read on scroll failed: %{public}s', JSON.stringify(e));
          this.loadFailed = true;
        });
      }
    }
  }

  private async doSync(): Promise<void> {
    this.refreshing = true;
    try {
      await this.store.syncAll();
      await this.reload();
    } catch (e) {
      hilog.error(0x0001, TAG, 'sync failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    } finally {
      this.refreshing = false;
    }
  }

  /** What the article opens with: the feed's own choice when it has one, else the app setting. */
  private openerOf(item: FeedItem): string {
    let per = '';
    for (const f of this.feeds) {
      if (f.id === item.feedId) {
        per = f.openArticlesWith;
        break;
      }
    }
    if (per === 'reader') {
      return ITEM_OPENER_READER;
    }
    if (per === 'custom_tab') {
      return ITEM_OPENER_CUSTOM_TAB;
    }
    if (per === 'browser') {
      return ITEM_OPENER_BROWSER;
    }
    return this.settings.itemOpener;
  }

  private async openBrowser(url: string): Promise<void> {
    if (url === '') {
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const want: Want = { action: 'ohos.want.action.viewData', entities: ['entity.system.browsable'], uri: url };
    try {
      await context.startAbility(want);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'no browser for the link: %{public}s', JSON.stringify(e));
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_activity_for_link') });
    }
  }

  private async open(item: FeedItem): Promise<void> {
    try {
      await this.store.markRead(item.id, true);
      const opener = this.openerOf(item);
      if (opener === ITEM_OPENER_BROWSER) {
        await this.reload();
        await this.openBrowser(item.url);
        return;
      }
      await this.reload();
      this.pathStack.pushPathByName(opener === ITEM_OPENER_CUSTOM_TAB ? 'ArticleWeb' : 'Reader', item.id);
    } catch (e) {
      hilog.error(0x0001, TAG, 'open article failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  /** The feeds the current scope shows: one feed, the feeds of a tag, or every feed. */
  private visibleFeeds(): Feed[] {
    if (this.scopeFeedId !== '') {
      return this.feeds.filter((f: Feed) => f.id === this.scopeFeedId);
    }
    if (this.scopeTag !== '') {
      return this.feeds.filter((f: Feed) => f.tag === this.scopeTag);
    }
    return this.feeds;
  }

  /** Edit feed: one visible feed opens its editor; several ask which one first. */
  private onEditFeed(): void {
    const visible: Feed[] = this.visibleFeeds();
    if (visible.length === 1) {
      this.pathStack.pushPathByName('EditFeed', visible[0].id);
    } else {
      this.editPickFeeds = visible;
      this.editPickShown = true;
    }
  }

  private onDeleteFeed(): void {
    this.deleteFeeds = this.visibleFeeds();
    const checked: boolean[] = [];
    for (let i = 0; i < this.deleteFeeds.length; i++) {
      checked.push(false);
    }
    this.deleteChecked = checked;
    this.deleteShown = true;
  }

  private toggleDelete(index: number): void {
    const next: boolean[] = this.deleteChecked.slice();
    if (index >= 0 && index < next.length) {
      next[index] = !next[index];
    }
    this.deleteChecked = next;
  }

  private async doDelete(): Promise<void> {
    this.deleteShown = false;
    try {
      for (let i = 0; i < this.deleteFeeds.length; i++) {
        if (this.deleteChecked[i]) {
          await this.store.deleteFeed(this.deleteFeeds[i].id);
        }
      }
      await this.reload();
    } catch (e) {
      hilog.error(0x0001, TAG, 'delete feed failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  private async doExport(): Promise<void> {
    try {
      await this.store.exportOpmlToFile();
      this.exportedShown = true;
    } catch (e) {
      hilog.error(0x0001, TAG, 'export OPML failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  @Builder
  barActions() {
    IconButton({
      symbol: Icons.search, label: $r('app.string.add_feed'), eid: 'open_search',
      onTap: () => {
        this.pathStack.pushPathByName('AddFeed', '');
      }
    })
    IconButton({
      symbol: Icons.filter, label: $r('app.string.filter_noun'), eid: 'open_filter',
      onTap: () => {
        this.filterShown = true;
      }
    })
    IconButton({
      symbol: Icons.more, label: $r('app.string.open_menu'), eid: 'open_menu',
      onTap: () => {
        this.menuShown = true;
      }
    }).bindMenu(this.menuShown, this.menu, { onDisappear: () => { this.menuShown = false; } })
  }

  @Builder
  menu() {
    Menu() {
      MenuItem({ content: $r('app.string.mark_all_as_read') })
        .id('menu_mark_all_read')
        .onClick(() => {
          this.menuShown = false;
          this.markAllRead();
        })
      MenuItem({ content: $r('app.string.synchronize_feeds') })
        .id('menu_sync_feeds')
        .onClick(() => {
          this.menuShown = false;
          this.doSync();
        })
      MenuItem({ content: $r('app.string.add_feed') })
        .id('menu_add_feed')
        .onClick(() => {
          this.menuShown = false;
          this.pathStack.pushPathByName('AddFeed', '');
        })
      MenuItem({ content: $r('app.string.edit_feed') })
        .id('menu_edit_feed')
        .onClick(() => {
          this.menuShown = false;
          this.onEditFeed();
        })
      MenuItem({ content: $r('app.string.delete_feed') })
        .id('menu_delete_feed')
        .onClick(() => {
          this.menuShown = false;
          this.onDeleteFeed();
        })
      MenuItem({ content: $r('app.string.import_feeds_from_opml') })
        .id('menu_import_opml')
        .onClick(() => {
          this.menuShown = false;
          this.pathStack.pushPathByName('OpmlImport', '');
        })
      MenuItem({ content: $r('app.string.export_feeds_to_opml') })
        .id('menu_export_opml')
        .onClick(() => {
          this.menuShown = false;
          this.doExport();
        })
      MenuItem({ content: $r('app.string.title_Settings') })
        .id('menu_settings')
        .onClick(() => {
          this.menuShown = false;
          this.pushSettings();
        })
    }
  }

  @Builder
  filterContent() {
    Column({ space: Space.s }) {
      ChoiceRow({
        title: $r('app.string.unread_adjective'),
        selected: this.onlyUnread,
        eid: 'filter_unread',
        onTap: () => {
          this.onlyUnread = !this.onlyUnread;
        }
      })
      ChoiceRow({
        title: $r('app.string.saved_adjective'),
        selected: this.onlySaved,
        eid: 'filter_saved',
        onTap: () => {
          this.onlySaved = !this.onlySaved;
        }
      })
      ChoiceRow({
        title: $r('app.string.read_adjective'),
        selected: this.onlyRead,
        eid: 'filter_read',
        onTap: () => {
          this.onlyRead = !this.onlyRead;
        }
      })
      PrimaryButton({
        label: $r('app.string.kit_ok'),
        eid: 'filter_done',
        onTap: () => {
          this.filterShown = false;
          this.reload();
        }
      })
    }
    .width('100%')
    .padding(Space.l)
  }

  /** The feeds to pick from when several are shown and Edit feed was tapped. */
  @Builder
  editPickContent() {
    Column({ space: Space.s }) {
      Repeat<Feed>(this.editPickFeeds).each((ri: RepeatItem<Feed>) => {
        ChoiceRow({
          title: ri.item.title,
          selected: false,
          eid: 'edit_feed_row_' + ri.index,
          onTap: () => {
            this.editPickShown = false;
            this.pathStack.pushPathByName('EditFeed', ri.item.id);
          }
        })
      })
        .key((feed: Feed) => feed.id)
    }
    .width('100%')
  }

  /** The feeds Delete feed can remove, each with a tick. */
  @Builder
  deleteContent() {
    Column({ space: Space.s }) {
      Repeat<Feed>(this.deleteFeeds).each((ri: RepeatItem<Feed>) => {
        DataRow({
          title: ri.item.title,
          check: this.deleteChecked[ri.index] === true ? 'done' : 'open',
          eid: 'delete_feed_row_' + ri.index,
          checkId: 'delete_feed_check_' + ri.index,
          onTap: () => {
            this.toggleDelete(ri.index);
          },
          onCheck: () => {
            this.toggleDelete(ri.index);
          }
        })
      })
        .key((feed: Feed) => feed.id)
    }
    .width('100%')
  }

  @Builder
  swipeReadBar() {
    Row({ space: Space.s }) {
      SymbolGlyph(Icons.check).fontSize(Size.icon).fontColor([AppColors.onBrand])
      Text($r('app.string.mark_as_read')).fontSize(Type.body).fontColor(AppColors.onBrand)
    }
    .height('100%')
    .padding({ left: Space.l, right: Space.l })
    .backgroundColor(AppColors.brand)
  }

  private readingTimeOf(item: FeedItem): string {
    return readingTimeText(item.contentText === '' ? item.summary : item.contentText);
  }

  @Builder
  listContent() {
    if (this.settings.pagingMode) {
      Swiper() {
        Repeat<FeedItem>(this.items).each((ri: RepeatItem<FeedItem>) => {
          Column() {
            ArticleCard({
              eid: 'article_row_' + ri.index,
              titleId: 'article_title_' + ri.index,
              unreadId: 'article_unread_' + ri.index,
              imageId: 'article_image_' + ri.index,
              title: ri.item.title,
              summary: ri.item.summary,
              image: ri.item.image,
              feedName: this.nameOf(ri.item.feedId),
              date: feedDate(ri.item.datePublished),
              readingTime: this.readingTimeOf(ri.item),
              unread: !ri.item.read,
              bookmarked: ri.item.bookmarked,
              style: this.settings.feedItemStyle,
              showThumbnail: this.showThumbnails(),
              maxLines: this.settings.maxLines,
              showOnlyTitle: this.settings.showOnlyTitles,
              showReadingTime: this.settings.showReadingTime,
              onTap: () => {
                this.open(ri.item);
              }
            })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ left: Space.l, right: Space.l })
        })
          .key((item: FeedItem) => `${item.id}_${item.read}_${item.bookmarked}_${item.title}`)
      }
      .id('article_list')
      .width('100%')
      .height('100%')
      .indicator(true)
    } else {
      List({ space: Space.m }) {
        Repeat<FeedItem>(this.items).each((ri: RepeatItem<FeedItem>) => {
          ListItem() {
            ArticleCard({
              eid: 'article_row_' + ri.index,
              titleId: 'article_title_' + ri.index,
              unreadId: 'article_unread_' + ri.index,
              imageId: 'article_image_' + ri.index,
              title: ri.item.title,
              summary: ri.item.summary,
              image: ri.item.image,
              feedName: this.nameOf(ri.item.feedId),
              date: feedDate(ri.item.datePublished),
              readingTime: this.readingTimeOf(ri.item),
              unread: !ri.item.read,
              bookmarked: ri.item.bookmarked,
              style: this.settings.feedItemStyle,
              showThumbnail: this.showThumbnails(),
              maxLines: this.settings.maxLines,
              showOnlyTitle: this.settings.showOnlyTitles,
              showReadingTime: this.settings.showReadingTime,
              onTap: () => {
                this.open(ri.item);
              }
            })
          }
          .swipeAction({
            end: {
              builder: () => {
                this.swipeReadBar();
              },
              onAction: () => {
                this.markRead(ri.item.id);
              }
            }
          })
        })
          .key((item: FeedItem) => `${item.id}_${item.read}_${item.bookmarked}_${item.title}_${item.datePublished}`)
          .virtualScroll()
      }
      .id('article_list')
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .contentEndOffset(96)
      .padding({ left: Space.l, right: Space.l, top: Space.m })
      .onScrollIndex((start: number) => {
        if (this.settings.markAsReadOnScroll) {
          this.markAboveRead(start);
        }
      })
    }
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        AppBar({
          title: this.title,
          showBack: false,
          leading: 'menu',
          backId: 'open_drawer',
          onBack: () => {
            this.drawerShown = true;
          },
          actions: () => {
            this.barActions();
          }
        })
        if (this.onlyUnread && !this.onlyRead && !this.scopeSaved && !this.onlySaved) {
          Text($r('app.string.showing_only_unread_articles'))
            .id('filter_banner')
            .fontSize(Type.secondary)
            .fontColor(AppColors.textSecondary)
            .width('100%')
            .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.s })
            .backgroundColor(AppColors.surface)
        }
        if (this.items.length === 0) {
          EmptyFeedState({
            onOpenFeed: () => {
              this.drawerShown = true;
            },
            onAddFeed: () => {
              this.pathStack.pushPathByName('AddFeed', '');
            }
          })
        } else {
          Stack() {
            Refresh({ refreshing: this.refreshing }) {
              this.listContent();
            }
            .width('100%')
            .height('100%')
            .onRefreshing(() => {
              this.doSync();
            })
          }
          .layoutWeight(1)
          .width('100%')
        }
      }
      .width('100%')
      .height('100%')

      if (this.items.length > 0 && this.settings.showFab) {
        Fab({
          symbol: Icons.check,
          label: $r('app.string.mark_all_as_read'),
          eid: 'mark_all_read',
          onTap: () => {
            this.markAllRead();
          }
        })
      }

      if (this.loadFailed) {
        Snackbar({
          message: $r('app.string.load_failed'),
          actionLabel: $r('app.string.kit_ok'),
          eid: 'error_bar',
          actionId: 'error_dismiss',
          onAction: () => {
            this.loadFailed = false;
          }
        })
      }

      BottomSheet({
        shown: this.filterShown,
        title: $r('app.string.filter_noun'),
        eid: 'filter_sheet',
        onClose: () => {
          this.filterShown = false;
        },
        content: () => {
          this.filterContent();
        }
      })

      NavDrawer({
        shown: this.drawerShown,
        items: this.drawerItems,
        current: this.currentDrawerId,
        onPick: (id: string) => {
          this.pick(id);
        },
        onClose: () => {
          this.drawerShown = false;
        }
      })

      ContentDialog({
        shown: this.editPickShown,
        title: $r('app.string.edit_feed'),
        confirmLabel: '',
        cancelId: 'edit_feed_cancel',
        content: () => {
          this.editPickContent();
        },
        onClose: () => {
          this.editPickShown = false;
        }
      })

      ContentDialog({
        shown: this.deleteShown,
        title: $r('app.string.delete_feed'),
        confirmLabel: $r('app.string.kit_ok'),
        confirmId: 'delete_feed_ok',
        cancelId: 'delete_feed_cancel',
        content: () => {
          this.deleteContent();
        },
        onConfirm: () => {
          this.doDelete();
        },
        onClose: () => {
          this.deleteShown = false;
        }
      })

      if (this.exportedShown) {
        Snackbar({
          message: $r('app.string.exported_opml'),
          actionLabel: $r('app.string.kit_ok'),
          eid: 'export_bar',
          actionId: 'export_dismiss',
          onAction: () => {
            this.exportedShown = false;
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.background)
    .id('page_FeedList')
  }
}
