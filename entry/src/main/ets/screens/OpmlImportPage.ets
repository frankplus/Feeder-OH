// Screen "OpmlImport": Feeder's "Import feeds from OPML". A field for the OPML file's URL and an Import
// action; below, what the file holds - "Import N feeds with M tags?" and the feeds' titles and URLs - with OK
// to add them and Cancel to go back. A file that is not OPML, or one that cannot be read, says so instead.
// Keep the root id 'page_OpmlImport', the pathStack consumer and this frame (Column > AppBar, then the content,
// with OK/Cancel pinned under the scroll): the factory's walker and the navigation host rely on them.
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Space, Type } from '../theme/Theme';
import { AppBar, ListRow, PrimaryButton, SecondaryButton, TextField } from '../kit/Kit';
import { OpmlFeed, ParsedOpml, parseOpml } from '../model/Opml';
import { FeedStore } from '../model/FeedStore';

const TAG = 'OpmlImport';

const STATUS_INITIAL = 'initial';
const STATUS_LOADING = 'loading';
const STATUS_ERROR = 'error';
const STATUS_EMPTY = 'empty';
const STATUS_PREVIEW = 'preview';

@ComponentV2
export struct OpmlImportPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local url: string = '';
  @Local feeds: OpmlFeed[] = [];
  @Local status: string = STATUS_INITIAL;
  @Local feedCountText: string = '';
  @Local tagCountText: string = '';
  @Local importing: boolean = false;
  @Local saving: boolean = false;
  private xml: string = '';
  private store: FeedStore = FeedStore.getInstance();

  /** The plural resource for a count, as "1 feed" or "N feeds" (the file's feeds_count_one / feeds_count_other). */
  private plural(oneName: string, otherName: string, n: number): string {
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    return n === 1
      ? ctx.resourceManager.getStringByNameSync(oneName)
      : ctx.resourceManager.getStringByNameSync(otherName, n);
  }

  /** How many distinct, non-blank tags the parsed feeds carry (the original counts a tag per tagged feed). */
  private tagCount(): number {
    const seen: Set<string> = new Set<string>();
    for (const f of this.feeds) {
      const t: string = f.tag.trim();
      if (t !== '') {
        seen.add(t);
      }
    }
    return seen.size;
  }

  /** Fetches the OPML at the typed URL and parses it: what it holds, or why it could not be read. */
  private async doImport(): Promise<void> {
    this.status = STATUS_LOADING;
    this.feeds = [];
    this.feedCountText = '';
    this.tagCountText = '';
    this.xml = '';
    this.importing = true;
    try {
      const xml: string = await this.store.fetchOpml(this.url);
      const parsed: ParsedOpml = parseOpml(xml);
      this.xml = xml;
      this.feeds = parsed.feeds;
      if (parsed.feeds.length === 0) {
        this.status = STATUS_EMPTY;
      } else {
        this.feedCountText = this.plural('feeds_count_one', 'feeds_count_other', parsed.feeds.length);
        this.tagCountText = this.plural('tags_count_one', 'tags_count_other', this.tagCount());
        this.status = STATUS_PREVIEW;
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'import failed: %{public}s', JSON.stringify(e));
      this.feeds = [];
      this.xml = '';
      this.status = STATUS_ERROR;
    } finally {
      this.importing = false;
    }
  }

  /** Saves the parsed feeds, goes back, and starts a sync without holding the screen open for it. */
  private async confirmImport(): Promise<void> {
    this.saving = true;
    try {
      await this.store.importOpml(this.xml);
    } catch (e) {
      hilog.error(0x0001, TAG, 'save OPML failed: %{public}s', JSON.stringify(e));
      this.feeds = [];
      this.status = STATUS_ERROR;
      this.saving = false;
      return;
    }
    this.getUIContext().getFocusController().clearFocus();
    this.pathStack.pop();
    // The feeds are saved; the sync catches up in the background so the screen is not held open for it.
    this.store.syncAll().catch((e: Object) => {
      hilog.warn(0x0001, TAG, 'sync after import failed: %{public}s', JSON.stringify(e));
      this.status = STATUS_ERROR;
    });
  }

  /** What the file holds, or why it could not be read (the original's OpmlImportView states). */
  private statusLabel(): ResourceStr {
    if (this.status === STATUS_ERROR) {
      return $r('app.string.failed_to_import_OPML');
    }
    if (this.status === STATUS_EMPTY) {
      return $r('app.string.no_feeds');
    }
    if (this.status === STATUS_PREVIEW) {
      return $r('app.string.import_x_feeds_with_y_tags', this.feedCountText, this.tagCountText);
    }
    if (this.status === STATUS_LOADING) {
      return $r('app.string.importing');
    }
    return '';
  }

  @Builder
  statusText() {
    Text(this.statusLabel())
      .id('opml_status')
      .width('100%')
      .constraintSize({ minHeight: 24 })
      .fontSize(Type.subtitle)
      .fontColor(this.status === STATUS_ERROR ? AppColors.danger : AppColors.textPrimary)
      .maxLines(4)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
  }

  /** The feeds the file holds: each its title and URL, the row carrying the file's order (opml_feed_<index>). */
  @Builder
  feedList() {
    Column({ space: Space.s }) {
      Repeat<OpmlFeed>(this.feeds).each((ri: RepeatItem<OpmlFeed>) => {
        ListRow({
          title: ri.item.title,
          subtitle: ri.item.url,
          eid: 'opml_feed_' + ri.index
        })
      })
        .key((item: OpmlFeed, index: number) => `${index}_${item.url}_${item.title}`)
    }
    .width('100%')
  }

  @Builder
  form() {
    Column({ space: Space.l }) {
      TextField({
        label: $r('app.string.opml_url'),
        hint: $r('app.string.opml_url_hint'),
        text: this.url,
        inputType: InputType.Normal,
        eid: 'opml_url_input',
        onChange: (v: string) => {
          this.url = v;
        }
      })
      SecondaryButton({
        label: $r('app.string.opml_import_verb'),
        eid: 'opml_import',
        isEnabled: !this.importing,
        onTap: () => {
          this.doImport();
        }
      })
      this.statusText()
      if (this.feeds.length > 0) {
        this.feedList()
      }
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
          eid: 'opml_cancel',
          onTap: () => {
            this.pathStack.pop();
          }
        })
      }
      .layoutWeight(1)
      Column() {
        PrimaryButton({
          label: $r('app.string.kit_ok'),
          eid: 'opml_ok',
          isEnabled: this.feeds.length > 0,
          busy: this.saving,
          onTap: () => {
            this.confirmImport();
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
      Column() {
        AppBar({
          title: $r('app.string.title_OpmlImport'),
          backId: 'nav_back',
          onBack: () => {
            this.pathStack.pop();
          }
        })
        Scroll() {
          this.form()
        }
        .layoutWeight(1)
        .width('100%')
        .align(Alignment.Top)
        .scrollBar(BarState.Off)

        this.actions();
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .backgroundColor(AppColors.background)
    .id('page_OpmlImport')
  }
}
