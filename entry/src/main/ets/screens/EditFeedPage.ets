// Screen "EditFeed": Feeder's "Edit feed". One feed: its URL, the Title and Tag it is saved under, and its own
// options - fetch images, notify for new items, extra unique IDs, what its articles open with, and its block and
// allow rules. OK saves the feed and its options; a URL that is not a URL is refused, and Back leaves without saving.
// Keep the root id 'page_EditFeed', the pathStack consumer and this frame (Stack > Column > AppBar, then the
// content, with OK/Cancel pinned under the scroll): the factory's walker and the navigation host rely on them.
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Space, Type } from '../theme/Theme';
import { AppBar, ChoiceRow, PrimaryButton, SectionHeader, SecondaryButton, TextField, ToggleRow } from '../kit/Kit';
import { Feed } from '../model/Feed';
import { FeedStore } from '../model/FeedStore';

const TAG = 'EditFeed';

const OPEN_READER = 'reader';
const OPEN_CUSTOM_TAB = 'custom_tab';
const OPEN_BROWSER = 'browser';

function hasScheme(value: string): boolean {
  return /^[a-zA-Z][a-zA-Z0-9+.-]*:[^\s]/.test(value.trim());
}

@ComponentV2
export struct EditFeedPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local routeParam: string = '';
  @Local url: string = '';
  @Local title: string = '';
  @Local defaultTitle: string = '';
  @Local tag: string = '';
  @Local fetchOgImages: boolean = false;
  @Local notify: boolean = false;
  @Local alternateId: boolean = false;
  @Local openWith: string = '';
  @Local blockRules: string = '';
  @Local allowRules: string = '';
  @Local saving: boolean = false;
  @Local loadFailed: boolean = false;
  private store: FeedStore = FeedStore.getInstance();

  private async load(): Promise<void> {
    try {
      const feed: Feed | null = this.routeParam === '' ? null : await this.store.getFeed(this.routeParam);
      if (feed === null) {
        this.loadFailed = true;
        return;
      }
      this.url = feed.url;
      this.title = feed.title;
      this.defaultTitle = feed.title;
      this.tag = feed.tag;
      this.fetchOgImages = feed.fetchOgImages;
      this.notify = feed.notify;
      this.alternateId = feed.alternateId;
      this.openWith = feed.openArticlesWith;
      this.blockRules = feed.blockRules;
      this.allowRules = feed.allowRules;
      this.loadFailed = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'load feed failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
    }
  }

  private isValidUrl(): boolean {
    return hasScheme(this.url);
  }

  private async save(): Promise<void> {
    if (!this.isValidUrl()) {
      return;
    }
    this.saving = true;
    try {
      const existing: Feed | null = this.routeParam === '' ? null : await this.store.getFeed(this.routeParam);
      const feed: Feed = existing === null ? new Feed() : existing;
      const typed: string = this.url.trim();
      feed.id = typed;
      feed.url = typed;
      feed.title = this.title.trim() === '' ? this.defaultTitle : this.title.trim();
      feed.tag = this.tag.trim();
      feed.fetchOgImages = this.fetchOgImages;
      feed.notify = this.notify;
      feed.alternateId = this.alternateId;
      feed.openArticlesWith = this.openWith;
      feed.blockRules = this.blockRules;
      feed.allowRules = this.allowRules;
      await this.store.updateFeed(feed);
      this.getUIContext().getFocusController().clearFocus();
      this.pathStack.pop();
    } catch (e) {
      hilog.error(0x0001, TAG, 'save feed failed: %{public}s', JSON.stringify(e));
      this.loadFailed = true;
      this.saving = false;
    }
  }

  @Builder
  openWithRow(label: ResourceStr, value: string, eid: string) {
    ChoiceRow({
      title: label,
      selected: this.openWith === value,
      eid: eid,
      onTap: () => {
        this.openWith = value;
      }
    })
  }

  @Builder
  form() {
    Column({ space: Space.l }) {
      TextField({
        label: $r('app.string.url'),
        text: this.url,
        eid: 'feed_url_input',
        error: this.isValidUrl() ? '' : $r('app.string.invalid_url'),
        errorId: 'edit_url_error',
        onChange: (v: string) => {
          this.url = v;
        }
      })
      TextField({
        label: $r('app.string.title'),
        text: this.title,
        placeholder: this.defaultTitle,
        eid: 'feed_title_input',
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

      Divider().color(AppColors.divider)

      ToggleRow({
        title: $r('app.string.fetch_og_images'),
        subtitle: $r('app.string.fetch_og_images_desc'),
        isOn: this.fetchOgImages,
        eid: 'toggle_fetch_og',
        onChange: (on: boolean) => {
          this.fetchOgImages = on;
        }
      })
      ToggleRow({
        title: $r('app.string.notify_for_new_items'),
        isOn: this.notify,
        eid: 'toggle_notify',
        onChange: (on: boolean) => {
          this.notify = on;
        }
      })
      ToggleRow({
        title: $r('app.string.generate_extra_unique_ids'),
        subtitle: $r('app.string.only_enable_for_bad_id_feeds'),
        isOn: this.alternateId,
        eid: 'toggle_alternate_id',
        onChange: (on: boolean) => {
          this.alternateId = on;
        }
      })

      Divider().color(AppColors.divider)

      SectionHeader({ title: $r('app.string.open_item_by_default_with') })
      this.openWithRow($r('app.string.use_app_default'), '', 'open_with_default')
      this.openWithRow($r('app.string.open_in_reader'), OPEN_READER, 'open_with_reader')
      this.openWithRow($r('app.string.open_in_custom_tab'), OPEN_CUSTOM_TAB, 'open_with_custom_tab')
      this.openWithRow($r('app.string.open_in_default_browser'), OPEN_BROWSER, 'open_with_browser')

      Divider().color(AppColors.divider)

      SectionHeader({ title: $r('app.string.article_filter_rules') })
      Text($r('app.string.article_filter_rules_desc'))
        .fontSize(Type.secondary)
        .fontColor(AppColors.textSecondary)
        .width('100%')
      TextField({
        label: $r('app.string.block_rules'),
        text: this.blockRules,
        placeholder: $r('app.string.article_rules_placeholder'),
        hint: $r('app.string.block_rules_desc'),
        eid: 'block_rules_input',
        onChange: (v: string) => {
          this.blockRules = v;
        }
      })
      TextField({
        label: $r('app.string.allow_rules'),
        text: this.allowRules,
        placeholder: $r('app.string.article_rules_placeholder'),
        hint: $r('app.string.allow_rules_desc'),
        eid: 'allow_rules_input',
        onChange: (v: string) => {
          this.allowRules = v;
        }
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Space.l, right: Space.l, top: Space.l, bottom: Space.l })
  }

  @Builder
  actions() {
    Row({ space: Space.m }) {
      Column() {
        SecondaryButton({
          label: $r('app.string.kit_cancel'),
          eid: 'edit_feed_cancel',
          onTap: () => {
            this.pathStack.pop();
          }
        })
      }
      .layoutWeight(1)
      Column() {
        PrimaryButton({
          label: $r('app.string.kit_ok'),
          eid: 'edit_feed_ok',
          isEnabled: this.isValidUrl(),
          busy: this.saving,
          onTap: () => {
            this.save();
          }
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.s, bottom: Space.l })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({
            title: $r('app.string.title_EditFeed'),
            backId: 'nav_back',
            onBack: () => {
              this.pathStack.pop();
            }
          })
          Scroll() {
            this.form();
          }
          .layoutWeight(1)
          .width('100%')
          .align(Alignment.Top)
          .scrollBar(BarState.Off)

          this.actions();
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
    .id('page_EditFeed')
    .onReady((ctx: NavDestinationContext) => {
      this.routeParam = (ctx.pathInfo.param as string) ?? '';
      this.load();
    })
  }
}
