// Screen "Reader": One article: its title, the feed it is from, the author and date, its estimated reading time,
// chips to save it and to mark it unread, and its HTML body rendered with images, links, lists and block quotes
// (the text takes the reader's text settings). The bar opens the article's own page in the app's web view, walks
// to the adjacent article when the reader options say so, and its overflow shares the article or opens it in a
// browser; an audio enclosure plays in the app. Keep the root id 'page_Reader', the pathStack consumer and this
// frame (Stack > Column > AppBar, then the content): the factory's walker and the navigation host rely on them.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { common, Want, wantConstant } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Space } from '../theme/Theme';
import { AppBar, Icons, IconButton, Snackbar } from '../kit/Kit';
import { FeedStore } from '../model/FeedStore';
import { FeedItem } from '../model/FeedItem';
import { bylineDate } from '../model/Format';
import { readingTimeSeconds, readingTimeText } from '../model/ReadingTime';
import { FeederSettings, SettingsStore, LINK_OPENER_BROWSER } from '../model/SettingsStore';
import { ArticleBody } from '../components/reader/ArticleBody';
import { ArticleAudio } from '../components/reader/ArticleAudio';
import { ReaderHeader } from '../components/reader/ReaderHeader';

const TAG = 'Reader';

interface StoredAttachment {
  url: string;
  mimeType: string;
}

@ComponentV2
export struct ReaderPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local routeParam: string = '';
  @Local articleTitle: string = '';
  @Local contentHtml: string = '';
  @Local articleUrl: string = '';
  @Local feedName: string = '';
  @Local byline: ResourceStr = '';
  @Local readingTime: ResourceStr = '';
  @Local saved: boolean = false;
  @Local unread: boolean = false;
  @Local audioUrl: string = '';
  @Local hasPrev: boolean = false;
  @Local hasNext: boolean = false;
  @Local menuShown: boolean = false;
  @Local loadFailed: boolean = false;
  @Local settings: FeederSettings = new FeederSettings();
  private store: FeedStore = FeedStore.getInstance();
  private settingsStore: SettingsStore = SettingsStore.getInstance();

  private async reload(): Promise<void> {
    try {
      this.settings = this.settingsStore.get();
      const item: FeedItem | null = this.routeParam === '' ? null : await this.store.getItem(this.routeParam);
      if (item === null) {
        this.articleTitle = '';
        this.contentHtml = '';
        this.articleUrl = '';
        this.feedName = '';
        this.byline = '';
        this.readingTime = '';
        this.saved = false;
        this.audioUrl = '';
        this.hasPrev = false;
        this.hasNext = false;
        this.loadFailed = false;
        return;
      }
      this.articleTitle = item.title;
      this.contentHtml = item.contentHtml;
      this.articleUrl = item.url;
      this.saved = item.bookmarked;
      this.unread = !item.read;
      this.audioUrl = this.audioOf(item);
      this.feedName = await this.store.feedTitle(item.feedId);
      const date = bylineDate(item.datePublished);
      this.byline = item.author === ''
        ? $r('app.string.on_date', date)
        : $r('app.string.by_author_on_date', item.author, date);
      const time = readingTimeText(item.contentText);
      const mins = readingTimeSeconds(item.contentText) / 60;
      this.readingTime = $r(Math.floor(mins) === 1 ? 'app.string.reading_time_one' : 'app.string.reading_time_other', time);
      await this.loadNeighbours(item);
      this.loadFailed = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'load article failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  /** The first audio enclosure of the article, or '' when it has none. */
  private audioOf(item: FeedItem): string {
    try {
      const atts = JSON.parse(item.attachments) as StoredAttachment[];
      if (!Array.isArray(atts)) {
        return '';
      }
      for (let i = 0; i < atts.length; i++) {
        const mime = atts[i].mimeType === undefined ? '' : atts[i].mimeType;
        if (mime.startsWith('audio/')) {
          return atts[i].url;
        }
      }
    } catch (e) {
      hilog.warn(0x0001, TAG, 'attachments read failed: %{public}s', JSON.stringify(e));
    }
    return '';
  }

  /** Whether there is an article before and after this one in its feed (the reader options walk to them). */
  private async loadNeighbours(item: FeedItem): Promise<void> {
    if (!this.settings.openAdjacent) {
      this.hasPrev = false;
      this.hasNext = false;
      return;
    }
    const list: FeedItem[] = await this.store.listItems(item.feedId, '', false, false, false);
    let at = -1;
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === item.id) {
        at = i;
        break;
      }
    }
    this.hasPrev = at > 0;
    this.hasNext = at >= 0 && at < list.length - 1;
  }

  private async toggleSave(): Promise<void> {
    if (this.routeParam === '') {
      return;
    }
    const next = !this.saved;
    this.saved = next;
    try {
      await this.store.setBookmarked(this.routeParam, next);
    } catch (e) {
      this.saved = !next;
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  private async markUnread(): Promise<void> {
    if (this.routeParam === '') {
      return;
    }
    try {
      await this.store.markRead(this.routeParam, false);
      this.unread = true;
    } catch (e) {
      hilog.error(0x0001, TAG, 'mark unread failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  /** Walk to the article before or after this one; the reader keeps the article it shows in its own state. */
  private async openNeighbour(delta: number): Promise<void> {
    const item: FeedItem | null = this.routeParam === '' ? null : await this.store.getItem(this.routeParam);
    if (item === null) {
      return;
    }
    const list: FeedItem[] = await this.store.listItems(item.feedId, '', false, false, false);
    let at = -1;
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === item.id) {
        at = i;
        break;
      }
    }
    const next = at + delta;
    if (at < 0 || next < 0 || next >= list.length) {
      return;
    }
    this.routeParam = list[next].id;
    try {
      await this.store.markRead(this.routeParam, true);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'mark read on next failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
    await this.reload();
  }

  private openWebView(): void {
    this.pathStack.pushPathByName('ArticleWeb', this.routeParam);
  }

  private async openBrowser(url: string): Promise<void> {
    if (url === '') {
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const want: Want = {
      action: 'ohos.want.action.viewData',
      entities: ['entity.system.browsable'],
      uri: url
    };
    try {
      await context.startAbility(want);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'no browser for the link: %{public}s', JSON.stringify(e));
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_activity_for_link') });
    }
  }

  /** A link in the body: the reader options say a custom tab (the app's web view) or the default browser. */
  private openLink(url: string): void {
    if (this.settings.linkOpener === LINK_OPENER_BROWSER) {
      this.openBrowser(url);
    } else {
      this.pathStack.pushPathByName('ArticleWeb', url);
    }
  }

  // OpenHarmony has no system share sheet outside HarmonyOS' ShareKit: the article's link goes to the apps that
  // take 'ohos.want.action.sendData' (the system lets the user pick among them), and to the clipboard when none does.
  private async share(): Promise<void> {
    if (this.articleUrl === '') {
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const want: Want = {
      action: 'ohos.want.action.sendData',
      type: 'text/plain',
      parameters: {
        [wantConstant.Params.SHARE_ABSTRACT_KEY]: this.articleUrl,
        [wantConstant.Params.CONTENT_TITLE_KEY]: this.articleTitle,
        'ohos.extra.text': this.articleUrl
      }
    };
    try {
      await context.startAbility(want);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'no app takes the share, copying: %{public}s', JSON.stringify(e));
      await this.copyLink();
    }
  }

  private async copyLink(): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.articleUrl);
      await pasteboard.getSystemPasteboard().setData(data);
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.copied_to_clipboard') });
    } catch (e) {
      hilog.error(0x0001, TAG, 'copy link failed: %{public}s', JSON.stringify(e));
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_activity_for_link') });
    }
  }

  @Builder
  barActions() {
    if (this.hasPrev) {
      IconButton({
        symbol: Icons.chevronLeft, label: $r('app.string.previous_article'), eid: 'reader_prev',
        onTap: () => {
          this.openNeighbour(-1);
        }
      })
    }
    if (this.hasNext) {
      IconButton({
        symbol: Icons.chevronRight, label: $r('app.string.next_article'), eid: 'reader_next',
        onTap: () => {
          this.openNeighbour(1);
        }
      })
    }
    IconButton({
      symbol: Icons.openExternal, label: $r('app.string.open_in_web_view'), eid: 'open_web_view',
      onTap: () => {
        this.openWebView();
      }
    })
    IconButton({
      symbol: Icons.more, label: $r('app.string.open_menu'), eid: 'reader_menu',
      onTap: () => {
        this.menuShown = true;
      }
    }).bindMenu(this.menuShown, this.menu, { onDisappear: () => { this.menuShown = false; } })
  }

  @Builder
  menu() {
    Menu() {
      MenuItem({ content: $r('app.string.share') })
        .id('menu_share')
        .onClick(() => {
          this.menuShown = false;
          this.share();
        })
      MenuItem({ content: $r('app.string.open_in_browser') })
        .id('menu_open_browser')
        .onClick(() => {
          this.menuShown = false;
          this.openBrowser(this.articleUrl);
        })
    }
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: this.feedName,
            backId: 'nav_back',
            onBack: () => {
              this.pathStack.pop();
            },
            actions: () => {
              this.barActions();
            }
          })
          ReaderHeader({
            title: this.articleTitle,
            feedName: this.feedName,
            byline: this.byline,
            readingTime: this.readingTime,
            saved: this.saved,
            unread: this.unread,
            onToggleSave: () => {
              this.toggleSave();
            },
            onMarkUnread: () => {
              this.markUnread();
            }
          })
          if (this.settings.useInAppAudioPlayer && this.audioUrl !== '') {
            Row() {
              ArticleAudio({ url: this.audioUrl })
            }
            .width('100%')
            .padding({ left: Space.l, right: Space.l, bottom: Space.s })
          }
          ArticleBody({
            html: this.contentHtml,
            baseUrl: this.articleUrl,
            textScale: this.settings.textScale,
            font: this.settings.font,
            justifyText: this.settings.justifyText,
            onOpenLink: (url: string) => {
              this.openLink(url);
            }
          })
        }
        .width('100%')
        .height('100%')

        if (this.loadFailed) {
          Snackbar({
            message: $r('app.string.failed_to_open_article'),
            actionLabel: $r('app.string.kit_ok'),
            eid: 'error_bar',
            actionId: 'error_dismiss',
            lifted: false,
            onAction: () => {
              this.loadFailed = false;
            }
          })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .backgroundColor(AppColors.background)
    .id('page_Reader')
    .onReady((ctx: NavDestinationContext) => {
      this.routeParam = (ctx.pathInfo.param as string) ?? '';
      this.reload();
    })
    .onShown(() => {
      this.reload();
    })
  }
}
