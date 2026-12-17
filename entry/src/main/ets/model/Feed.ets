// Entity "Feed" from the AppSpec (persistence: rdb). Generated shape; the data work item may extend it,
// keeping FeedData, toJSON and fromJSON in step with the fields.

/** Feed as plain data: what goes to storage and comes back from it. */
export interface FeedData {
  id: string;
  url: string;
  title: string;
  tag: string;
  notify: boolean;
  openArticlesWith: string;
  fetchOgImages: boolean;
  alternateId: boolean;
  blockRules: string;
  allowRules: string;
}

/** What a feed's articles open with by default (the original's PREF_VAL_OPEN_WITH_*). */
export const OPEN_WITH_APP_DEFAULT = '';

@ObservedV2
export class Feed {
  @Trace id: string = '';
  @Trace url: string = '';
  @Trace title: string = '';
  @Trace tag: string = '';
  @Trace notify: boolean = false;
  @Trace openArticlesWith: string = OPEN_WITH_APP_DEFAULT;
  @Trace fetchOgImages: boolean = false;
  @Trace alternateId: boolean = false;
  @Trace blockRules: string = '';
  @Trace allowRules: string = '';

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): FeedData {
    return {
      id: this.id,
      url: this.url,
      title: this.title,
      tag: this.tag,
      notify: this.notify,
      openArticlesWith: this.openArticlesWith,
      fetchOgImages: this.fetchOgImages,
      alternateId: this.alternateId,
      blockRules: this.blockRules,
      allowRules: this.allowRules,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as FeedData[]).map((d: FeedData) => Feed.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: FeedData): Feed {
    const item = new Feed();
    if (d.id !== undefined) {
      item.id = d.id;
    }
    if (d.url !== undefined) {
      item.url = d.url;
    }
    if (d.title !== undefined) {
      item.title = d.title;
    }
    if (d.tag !== undefined) {
      item.tag = d.tag;
    }
    if (d.notify !== undefined) {
      item.notify = d.notify;
    }
    if (d.openArticlesWith !== undefined) {
      item.openArticlesWith = d.openArticlesWith;
    }
    if (d.fetchOgImages !== undefined) {
      item.fetchOgImages = d.fetchOgImages;
    }
    if (d.alternateId !== undefined) {
      item.alternateId = d.alternateId;
    }
    if (d.blockRules !== undefined) {
      item.blockRules = d.blockRules;
    }
    if (d.allowRules !== undefined) {
      item.allowRules = d.allowRules;
    }
    return item;
  }
}
