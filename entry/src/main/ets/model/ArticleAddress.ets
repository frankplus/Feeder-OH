// The address the article web view opens. Its route parameter is either an article's id or, for a link tapped in the
// reader, a web address. An article's id starts with its feed's URL, so it looks like a web address too: whether the
// store knows the article decides, not how the parameter starts.
import { FeedItem } from './FeedItem';

/** The page to load for a route parameter and the article stored under it (null when there is none). */
export function pageAddress(param: string, item: FeedItem | null): string {
  if (item !== null) {
    return item.url;
  }
  return param.startsWith('http://') || param.startsWith('https://') ? param : '';
}
