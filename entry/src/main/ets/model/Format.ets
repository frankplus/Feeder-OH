// Dates as Feeder writes them, from fixed English names so the device's locale cannot change the order or the
// words (Feeder's own formatArticleDate and the article list's short date).
const WEEKDAYS: string[] = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const MONTHS: string[] = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'];
const MONTHS_SHORT: string[] = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/** The article list's date: "Oct 1, 2026". */
export function feedDate(ms: number): string {
  if (ms <= 0) {
    return '';
  }
  const d = new Date(ms);
  return MONTHS_SHORT[d.getMonth()] + ' ' + d.getDate() + ', ' + d.getFullYear();
}

/** The reader's byline date: "Wednesday, October 1, 2026 at 8:00 AM". */
export function bylineDate(ms: number): string {
  if (ms <= 0) {
    return '';
  }
  const d = new Date(ms);
  let h = d.getHours();
  const ampm = h < 12 ? 'AM' : 'PM';
  h = h % 12;
  if (h === 0) {
    h = 12;
  }
  const mm = d.getMinutes() < 10 ? '0' + d.getMinutes() : String(d.getMinutes());
  return WEEKDAYS[d.getDay()] + ', ' + MONTHS[d.getMonth()] + ' ' + d.getDate() + ', ' + d.getFullYear() +
    ' at ' + h + ':' + mm + ' ' + ampm;
}
