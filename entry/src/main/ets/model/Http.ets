// A plain HTTP GET for feeds and pages, over the system's http module. It returns the body, the status and the
// content type; a network failure or a non-2xx status becomes a FeedError so the caller can say what happened.
import { http } from '@kit.NetworkKit';
import { FeedError, FeedErrorCode } from './FeedParser';

export class HttpResult {
  status: number = 0;
  contentType: string = '';
  body: string = '';
  finalUrl: string = '';
}

const TIMEOUT_MS = 20000;

export async function httpGet(url: string): Promise<HttpResult> {
  if (!url.startsWith('http://') && !url.startsWith('https://')) {
    throw new FeedError(FeedErrorCode.InvalidUrl, 'Not an http url: ' + url);
  }
  const req = http.createHttp();
  try {
    const response = await req.request(url, {
      method: http.RequestMethod.GET,
      connectTimeout: TIMEOUT_MS,
      readTimeout: TIMEOUT_MS,
      header: { 'Accept': 'application/rss+xml, application/atom+xml, application/feed+json, application/json, text/xml, text/html, */*' }
    });
    const status = response.responseCode;
    if (status < 200 || status >= 300) {
      throw new FeedError(FeedErrorCode.HttpError, 'HTTP ' + status);
    }
    let body = '';
    if (typeof response.result === 'string') {
      body = response.result;
    } else {
      body = JSON.stringify(response.result);
    }
    if (body.length === 0) {
      throw new FeedError(FeedErrorCode.NoBody, 'Empty response');
    }
    const result = new HttpResult();
    result.status = status;
    result.body = body;
    result.contentType = contentTypeOf(response.header);
    result.finalUrl = url;
    return result;
  } finally {
    req.destroy();
  }
}

function contentTypeOf(header: Object | undefined): string {
  if (header === undefined) {
    return '';
  }
  const h = header as Record<string, string>;
  const keys = Object.keys(h);
  for (const k of keys) {
    const lower = k.toLowerCase().split('-').join('');
    if (lower === 'contenttype') {
      const v = h[k];
      if (typeof v === 'string') {
        return v;
      }
    }
  }
  return '';
}
