// Entity "Feed" from the AppSpec (persistence: rdb). Generated shape; the data work item may extend it,
// keeping FeedData, toJSON and fromJSON in step with the fields.

/** Feed as plain data: what goes to storage and comes back from it. */
export interface FeedData {
  id: string;
  url: string;
  title: string;
  tag: string;
  notify: boolean;
}

@ObservedV2
export class Feed {
  @Trace id: string = '';
  @Trace url: string = '';
  @Trace title: string = '';
  @Trace tag: string = '';
  @Trace notify: boolean = false;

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
    return item;
  }
}
