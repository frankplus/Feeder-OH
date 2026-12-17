// The estimated reading time of an article, as the original computes it: 220 words a minute. The list shows it
// under the byline when the reading settings ask for it, and the reader always shows it. Pure text in, text out,
// so a unit test can pin the format the screens display.
export function readingTimeSeconds(text: string): number {
  const trimmed = text.trim();
  if (trimmed === '') {
    return 0;
  }
  const words = trimmed.split(/\s+/).length;
  return Math.round(words * 60 / 220);
}

/** The reading time as M:SS, e.g. "1:42". */
export function readingTimeText(text: string): string {
  const secs = readingTimeSeconds(text);
  const mins = Math.floor(secs / 60);
  const rest = secs % 60;
  return mins + ':' + (rest < 10 ? '0' + rest : String(rest));
}
