// Entity "FeedItem" from the AppSpec (persistence: rdb). Generated shape; the data work item may extend it,
// keeping FeedItemData, toJSON and fromJSON in step with the fields.

/** FeedItem as plain data: what goes to storage and comes back from it. */
export interface FeedItemData {
  id: string;
  feedId: string;
  guid: string;
  url: string;
  title: string;
  contentHtml: string;
  contentText: string;
  summary: string;
  image: string;
  author: string;
  datePublished: number;
  dateModified: number;
  tags: string;
  attachments: string;
  read: boolean;
  bookmarked: boolean;
  hasFeedImage: boolean;
}

@ObservedV2
export class FeedItem {
  @Trace id: string = '';
  @Trace feedId: string = '';
  @Trace guid: string = '';
  @Trace url: string = '';
  @Trace title: string = '';
  @Trace contentHtml: string = '';
  @Trace contentText: string = '';
  @Trace summary: string = '';
  @Trace image: string = '';
  @Trace author: string = '';
  @Trace datePublished: number = 0;
  @Trace dateModified: number = 0;
  @Trace tags: string = '';
  @Trace attachments: string = '';
  @Trace read: boolean = false;
  @Trace bookmarked: boolean = false;
  @Trace hasFeedImage: boolean = false;

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): FeedItemData {
    return {
      id: this.id,
      feedId: this.feedId,
      guid: this.guid,
      url: this.url,
      title: this.title,
      contentHtml: this.contentHtml,
      contentText: this.contentText,
      summary: this.summary,
      image: this.image,
      author: this.author,
      datePublished: this.datePublished,
      dateModified: this.dateModified,
      tags: this.tags,
      attachments: this.attachments,
      read: this.read,
      bookmarked: this.bookmarked,
      hasFeedImage: this.hasFeedImage,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as FeedItemData[]).map((d: FeedItemData) => FeedItem.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: FeedItemData): FeedItem {
    const item = new FeedItem();
    if (d.id !== undefined) {
      item.id = d.id;
    }
    if (d.feedId !== undefined) {
      item.feedId = d.feedId;
    }
    if (d.guid !== undefined) {
      item.guid = d.guid;
    }
    if (d.url !== undefined) {
      item.url = d.url;
    }
    if (d.title !== undefined) {
      item.title = d.title;
    }
    if (d.contentHtml !== undefined) {
      item.contentHtml = d.contentHtml;
    }
    if (d.contentText !== undefined) {
      item.contentText = d.contentText;
    }
    if (d.summary !== undefined) {
      item.summary = d.summary;
    }
    if (d.image !== undefined) {
      item.image = d.image;
    }
    if (d.author !== undefined) {
      item.author = d.author;
    }
    if (d.datePublished !== undefined) {
      item.datePublished = d.datePublished;
    }
    if (d.dateModified !== undefined) {
      item.dateModified = d.dateModified;
    }
    if (d.tags !== undefined) {
      item.tags = d.tags;
    }
    if (d.attachments !== undefined) {
      item.attachments = d.attachments;
    }
    if (d.read !== undefined) {
      item.read = d.read;
    }
    if (d.bookmarked !== undefined) {
      item.bookmarked = d.bookmarked;
    }
    if (d.hasFeedImage !== undefined) {
      item.hasFeedImage = d.hasFeedImage;
    }
    return item;
  }
}
