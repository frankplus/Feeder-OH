// Screen "ArticleWeb": The article's own page, from the feed, in the app's web view.
// Keep the root id 'page_ArticleWeb', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { hilog } from '@kit.PerformanceAnalysisKit';
import { webview } from '@kit.ArkWeb';
import { AppColors, Size, Space, Type } from '../theme/Theme';
import { AppBar, Icons, SecondaryButton } from '../kit/Kit';
import { FeedStore } from '../model/FeedStore';
import { FeedItem } from '../model/FeedItem';

const TAG = 'ArticleWeb';

@ComponentV2
export struct ArticleWebPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  /** The id of the article this screen shows (its NavDestination parameter). */
  @Local itemId: string = '';
  /** The article's own page address; empty when the article or its url is missing. */
  @Local url: string = '';
  /** The page could not load (the network, an HTTP error) or the article could not be read. */
  @Local failed: boolean = false;
  private controller: webview.WebviewController = new webview.WebviewController();
  private store: FeedStore = FeedStore.getInstance();

  /** Read the article and take its own page's address. A parameter that is already a web address (the reader's
   *  "open links with" opens one) is loaded as it is. Called on the NavDestination's ready and shown. */
  private async load(): Promise<void> {
    if (this.itemId.startsWith('http://') || this.itemId.startsWith('https://')) {
      if (this.url !== this.itemId) {
        this.failed = false;
        this.url = this.itemId;
      }
      return;
    }
    try {
      const item: FeedItem | null = await this.store.getItem(this.itemId);
      const next = item === null ? '' : item.url;
      if (next !== this.url) {
        this.failed = false;
        this.url = next;
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'read article failed: %{public}s', JSON.stringify(e));
      this.failed = true;
    }
  }

  /** The error state's action: read the article again and reload the page it points at. */
  private retry(): void {
    this.failed = false;
    this.load();
    if (this.url !== '') {
      try {
        this.controller.refresh();
      } catch (e) {
        hilog.error(0x0001, TAG, 'reload web view failed: %{public}s', JSON.stringify(e));
        this.failed = true;
      }
    }
  }

  @Builder
  errorState() {
    Column({ space: Space.s }) {
      SymbolGlyph(Icons.error)
        .fontSize(Size.icon)
        .fontColor([AppColors.iconSecondary])
        .margin({ bottom: Space.s })
      Text($r('app.string.error'))
        .id('error_title')
        .fontSize(Type.subtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
        .textAlign(TextAlign.Center)
      Text($r('app.string.could_not_load_url'))
        .id('error_message')
        .fontSize(Type.secondary)
        .fontColor(AppColors.textSecondary)
        .textAlign(TextAlign.Center)
      SecondaryButton({
        label: $r('app.string.retry'),
        eid: 'retry',
        fill: false,
        onTap: () => {
          this.retry();
        }
      })
        .margin({ top: Space.m })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .padding(Space.xxl)
    .backgroundColor(AppColors.background)
  }

  @Builder
  content() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.url !== '') {
        Web({ src: this.url, controller: this.controller })
          .id('article_web')
          .width('100%')
          .height('100%')
          .darkMode(WebDarkMode.Auto)
          .forceDarkAccess(true)
          .onPageEnd(() => {
            this.failed = false;
          })
          .onErrorReceive((event: OnErrorReceiveEvent) => {
            if (event.request.isMainFrame()) {
              hilog.error(0x0001, TAG, 'web error: %{public}s', event.error.getErrorInfo());
              this.failed = true;
            }
          })
          .onHttpErrorReceive((event: OnHttpErrorReceiveEvent) => {
            if (event.request.isMainFrame()) {
              this.failed = true;
            }
          })
      } else {
        Text($r('app.string.no_url'))
          .id('no_url')
          .fontSize(Type.body)
          .fontColor(AppColors.textSecondary)
          .textAlign(TextAlign.Center)
          .width('100%')
          .constraintSize({ minHeight: 24 })
          .padding(Space.xl)
      }
      if (this.failed) {
        this.errorState()
      }
    }
    .layoutWeight(1)
    .width('100%')
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.title_ArticleWeb'),
            onBack: () => {
              this.pathStack.pop();
            }
          })
          this.content()
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_ArticleWeb')
    .onReady((ctx: NavDestinationContext) => {
      this.itemId = ctx.pathInfo.param as string;
      this.load();
    })
    .onShown(() => {
      this.load();
    })
  }
}
