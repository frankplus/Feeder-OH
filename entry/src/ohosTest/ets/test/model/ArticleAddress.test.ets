// The web view opens the stored article's own page, though an article's id starts like a web address.
import { describe, expect, it } from '@ohos/hypium';
import { pageAddress } from '../../../../main/ets/model/ArticleAddress';
import { FeedItem } from '../../../../main/ets/model/FeedItem';

export default function articleAddressTest() {
  describe('ArticleAddressTest', () => {
    it('anArticleIdOpensTheArticlesPage', 0, () => {
      const item = new FeedItem();
      item.id = 'https://hnrss.org/frontpage|https://news.ycombinator.com/item?id=1';
      item.url = 'https://example.com/post';
      expect(pageAddress(item.id, item)).assertEqual('https://example.com/post');
      item.url = '';
      expect(pageAddress(item.id, item)).assertEqual('');
    })

    it('aLinkOpensAsItIs', 0, () => {
      expect(pageAddress('https://example.com/a|b', null)).assertEqual('https://example.com/a|b');
      expect(pageAddress('', null)).assertEqual('');
    })
  });
}
