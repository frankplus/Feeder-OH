// Screen "AddFeed": Feeder's "Add feed". A field for a feed or site URL and a Search button; below, the feed or
// feeds that URL holds (its title and description), with a Title and a Tag the feed is saved under, and an Add feed
// button. A URL that is not a feed says so instead of a result.
// Keep the root id 'page_AddFeed', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Radius, Size, Space, Type } from '../theme/Theme';
import { AppBar, Icons, PrimaryButton, SecondaryButton, TextField } from '../kit/Kit';
import { FeedError, FeedErrorCode } from '../model/FeedParser';
import { FeedStore } from '../model/FeedStore';
import { SearchResult } from '../model/SearchResult';
import { SearchResultCard } from '../components/addfeed/SearchResultCard';

const TAG = 'AddFeed';

@ComponentV2
export struct AddFeedPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local url: string = '';
  @Local results: SearchResult[] = [];
  @Local title: string = '';
  @Local tag: string = '';
  @Local errorText: ResourceStr = '';
  @Local adding: boolean = false;
  private store: FeedStore = FeedStore.getInstance();

  /** Fetches the URL and shows what it holds: a feed itself, or the feeds an HTML page links to; an error otherwise. */
  private async doSearch(): Promise<void> {
    this.errorText = '';
    this.results = [];
    try {
      const found: SearchResult[] = await this.store.searchFeed(this.url);
      this.results = found;
      this.title = found.length > 0 ? found[0].title : '';
    } catch (e) {
      hilog.error(0x0001, TAG, 'search failed: %{public}s', JSON.stringify(e));
      this.errorText = this.messageFor(e);
    }
  }

  /** The typed error the store and the parser report, as the original's words for it. */
  private messageFor(e: Object): ResourceStr {
    if (e instanceof FeedError) {
      switch (e.code) {
        case FeedErrorCode.InvalidUrl:
          return $r('app.string.invalid_url');
        case FeedErrorCode.NoAlternateFeeds:
          return $r('app.string.no_feeds_in_the_page');
        case FeedErrorCode.RSSParseError:
          return $r('app.string.failed_to_parse_rss_feed');
        case FeedErrorCode.UnsupportedContentType:
          return $r('app.string.unsupported_content_type');
        case FeedErrorCode.HttpError:
          return $r('app.string.http_error');
        case FeedErrorCode.NoBody:
          return $r('app.string.no_body_in_response');
        case FeedErrorCode.NotHtml:
          return $r('app.string.content_is_not_html');
        default:
          return $r('app.string.failed_to_parse_the_page');
      }
    }
    return $r('app.string.failed_to_download');
  }

  /** Saves the found feed under the Title and Tag and returns to the list, which reloads. */
  private async doAdd(): Promise<void> {
    this.errorText = '';
    this.adding = true;
    const feedUrl: string = this.results.length > 0 ? this.results[0].url : this.url;
    try {
      await this.store.addFeed(feedUrl, this.title, this.tag);
      this.getUIContext().getFocusController().clearFocus();
      this.pathStack.pop();
    } catch (e) {
      hilog.error(0x0001, TAG, 'add feed failed: %{public}s', JSON.stringify(e));
      this.errorText = this.messageFor(e);
      this.adding = false;
    }
  }

  @Builder
  resultList() {
    Column({ space: Space.m }) {
      Repeat<SearchResult>(this.results).each((ri: RepeatItem<SearchResult>) => {
        SearchResultCard({
          eid: 'result_card_' + ri.index,
          title: ri.item.title,
          description: ri.item.description,
          url: ri.item.url
        })
      })
        .key((item: SearchResult) => `${item.url}_${item.title}`)
    }
    .width('100%')
  }

  @Builder
  errorCard() {
    Row({ space: Space.s }) {
      SymbolGlyph(Icons.error)
        .fontSize(Size.icon)
        .fontColor([AppColors.danger])
      Text(this.errorText)
        .fontSize(Type.body)
        .fontColor(AppColors.danger)
        .layoutWeight(1)
        .constraintSize({ minHeight: 24 })
    }
    .id('add_feed_error')
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding(Space.l)
    .backgroundColor(AppColors.surface)
    .borderRadius(Radius.l)
  }

  /** The Title and Tag the feed is saved under, and the Add feed action, pinned under the Scroll so the keyboard
   *  cannot hide it. */
  @Builder
  feedForm() {
    Column({ space: Space.m }) {
      TextField({
        label: $r('app.string.title'),
        text: this.title,
        eid: 'title_input',
        onChange: (v: string) => {
          this.title = v;
        }
      })
      TextField({
        label: $r('app.string.tag'),
        text: this.tag,
        eid: 'tag_input',
        onChange: (v: string) => {
          this.tag = v;
        }
      })
      PrimaryButton({
        label: $r('app.string.add_feed'),
        eid: 'add_feed',
        busy: this.adding,
        onTap: () => {
          this.doAdd();
        }
      })
    }
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.m, bottom: Space.l })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.title_AddFeed'),
            onBack: () => {
              this.pathStack.pop();
            }
          })
          Scroll() {
            Column({ space: Space.l }) {
              TextField({
                label: $r('app.string.add_feed_search_hint'),
                hint: $r('app.string.search_feed_empty_hint'),
                text: this.url,
                eid: 'feed_url_input',
                inputType: InputType.Normal,
                onChange: (v: string) => {
                  this.url = v;
                }
              })
              SecondaryButton({
                label: $r('app.string.search_verb'),
                eid: 'search_feed',
                onTap: () => {
                  this.doSearch();
                }
              })

              if (this.errorText !== '') {
                this.errorCard();
              }
              if (this.results.length > 0) {
                this.resultList();
              }
            }
            .width('100%')
            .alignItems(HorizontalAlign.Center)
            .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.l })
          }
          .layoutWeight(1)
          .width('100%')
          .align(Alignment.Top)
          .scrollBar(BarState.Off)

          if (this.results.length > 0) {
            this.feedForm();
          }
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .backgroundColor(AppColors.background)
    .id('page_AddFeed')
  }
}
