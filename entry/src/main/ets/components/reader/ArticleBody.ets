// The article's HTML body, rendered by the platform's Web view. The body can hold images, links, lists and block
// quotes, so it is loaded as a whole document through the controller's loadData. The document takes the reader's
// text settings: the text scale, the font and whether the paragraphs are justified. A link the reader taps is
// handed back to the page, which opens it as the reader options say. The page scrolls inside the Web; it is not
// put in a Scroll of the page. Its id is article_content.
import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors } from '../../theme/Theme';
import { FONT_SYSTEM } from '../../model/SettingsStore';

const TAG = 'Reader';

@ComponentV2
export struct ArticleBody {
  /** The article's stored HTML. */
  @Param html: string = '';
  /** The article's own URL, base for relative links and images. */
  @Param baseUrl: string = '';
  /** The article's text scale: 1 is the original size. */
  @Param textScale: number = 1;
  /** The font family: the system's, or Roboto. */
  @Param font: string = 'Roboto';
  /** Whether the paragraphs are aligned to both edges. */
  @Param justifyText: boolean = false;
  @Event onOpenLink: (url: string) => void = (url: string) => {
  };
  private controller: webview.WebviewController = new webview.WebviewController();

  @Monitor('html', 'textScale', 'font', 'justifyText')
  onHtmlChanged(): void {
    this.load();
  }

  private fontFamily(): string {
    return this.font === FONT_SYSTEM ? 'system-ui, -apple-system, sans-serif' : 'Roboto, sans-serif';
  }

  private document(): string {
    const size = (16 * this.textScale).toFixed(1);
    const align = this.justifyText ? 'text-align:justify;' : '';
    return '<!DOCTYPE html><html><head>' +
      '<meta charset="utf-8">' +
      '<meta name="viewport" content="width=device-width, initial-scale=1">' +
      '<style>' +
      'html{color-scheme:light dark;}' +
      'html,body{background:Canvas;color:CanvasText;}' +
      'body{font-family:' + this.fontFamily() + ';font-size:' + size + 'px;line-height:1.5;margin:16px;word-wrap:break-word;' + align + '}' +
      'img{max-width:100%;height:auto;}' +
      'a{word-break:break-all;}' +
      'blockquote{margin-left:0;padding-left:16px;border-left:4px solid;opacity:0.85;}' +
      'pre{white-space:pre-wrap;}' +
      'table{max-width:100%;}' +
      '</style></head><body>' + this.html + '</body></html>';
  }

  private load(): void {
    try {
      const doc = this.document();
      if (this.baseUrl === '') {
        this.controller.loadData(doc, 'text/html', 'UTF-8');
      } else {
        this.controller.loadData(doc, 'text/html', 'UTF-8', this.baseUrl);
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'load html failed: %{public}s', JSON.stringify(e));
    }
  }

  build() {
    Web({ src: '', controller: this.controller })
      .id('article_content')
      .width('100%')
      .layoutWeight(1)
      .darkMode(WebDarkMode.Auto)
      .forceDarkAccess(true)
      .backgroundColor(AppColors.background)
      .onControllerAttached(() => {
        this.load();
      })
      .onLoadIntercept((event: OnLoadInterceptEvent) => {
        const url = event.data.getRequestUrl();
        if (url === this.baseUrl) {
          return false;
        }
        if (url.startsWith('http://') || url.startsWith('https://')) {
          this.onOpenLink(url);
          return true;
        }
        return false;
      })
  }
}
