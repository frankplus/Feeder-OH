// Entity "SearchResult" from the AppSpec (persistence: memory). Generated shape; the data work item may extend it,
// keeping SearchResultData, toJSON and fromJSON in step with the fields.

/** SearchResult as plain data: what goes to storage and comes back from it. */
export interface SearchResultData {
  url: string;
  title: string;
  description: string;
}

@ObservedV2
export class SearchResult {
  @Trace url: string = '';
  @Trace title: string = '';
  @Trace description: string = '';

  /**
   * JSON.stringify calls this, for one entity or a list of them. Without it the fields are written under internal
   * names (__ob_<field>) and nothing reads back.
   */
  toJSON(): SearchResultData {
    return {
      url: this.url,
      title: this.title,
      description: this.description,
    };
  }

  /** An entity from data read back: (JSON.parse(raw) as SearchResultData[]).map((d: SearchResultData) => SearchResult.fromJSON(d)). A field the data lacks keeps its initial value. */
  static fromJSON(d: SearchResultData): SearchResult {
    const item = new SearchResult();
    if (d.url !== undefined) {
      item.url = d.url;
    }
    if (d.title !== undefined) {
      item.title = d.title;
    }
    if (d.description !== undefined) {
      item.description = d.description;
    }
    return item;
  }
}
