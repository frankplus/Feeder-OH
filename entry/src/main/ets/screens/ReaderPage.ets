// Screen "Reader": One article: its title, the feed it is from, the author and date, its estimated reading time,
// a button to mark it unread again, and its HTML body rendered with images, links, lists and block quotes. The bar
// opens the article's own page in the app's web view, and its overflow shares the article or opens it in a browser.
// Keep the root id 'page_Reader', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { common, Want, wantConstant } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors } from '../theme/Theme';
import { AppBar, Icons, IconButton, Snackbar } from '../kit/Kit';
import { FeedStore } from '../model/FeedStore';
import { FeedItem } from '../model/FeedItem';
import { bylineDate } from '../model/Format';
import { wordCount } from '../model/FeedText';
import { ArticleBody } from '../components/reader/ArticleBody';
import { ReaderHeader } from '../components/reader/ReaderHeader';

const TAG = 'Reader';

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
  @Local menuShown: boolean = false;
  @Local loadFailed: boolean = false;
  private store: FeedStore = FeedStore.getInstance();

  private async reload(): Promise<void> {
    try {
      const item: FeedItem | null = this.routeParam === '' ? null : await this.store.getItem(this.routeParam);
      if (item === null) {
        this.articleTitle = '';
        this.contentHtml = '';
        this.articleUrl = '';
        this.feedName = '';
        this.byline = '';
        this.readingTime = '';
        this.loadFailed = false;
        return;
      }
      this.articleTitle = item.title;
      this.contentHtml = item.contentHtml;
      this.articleUrl = item.url;
      this.feedName = await this.store.feedTitle(item.feedId);
      const date = bylineDate(item.datePublished);
      this.byline = item.author === ''
        ? $r('app.string.on_date', date)
        : $r('app.string.by_author_on_date', item.author, date);
      const secs = Math.round(wordCount(item.contentText) * 60 / 220);
      const mins = Math.floor(secs / 60);
      const rest = secs % 60;
      const time = mins + ':' + (rest < 10 ? '0' + rest : String(rest));
      this.readingTime = $r(mins === 1 ? 'app.string.reading_time_one' : 'app.string.reading_time_other', time);
      this.loadFailed = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'load article failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  private async markUnread(): Promise<void> {
    if (this.routeParam === '') {
      return;
    }
    try {
      await this.store.markRead(this.routeParam, false);
    } catch (e) {
      hilog.error(0x0001, TAG, 'mark unread failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  private openWebView(): void {
    this.pathStack.pushPathByName('ArticleWeb', this.routeParam);
  }

  private async openBrowser(): Promise<void> {
    if (this.articleUrl === '') {
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const want: Want = {
      action: 'ohos.want.action.viewData',
      entities: ['entity.system.browsable'],
      uri: this.articleUrl
    };
    try {
      await context.startAbility(want);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'no browser for the link: %{public}s', JSON.stringify(e));
      this.getUIContext().getPromptAction().showToast({ message: $r('app.string.no_activity_for_link') });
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
          this.openBrowser();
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
            onMarkUnread: () => {
              this.markUnread();
            }
          })
          ArticleBody({ html: this.contentHtml, baseUrl: this.articleUrl })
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
