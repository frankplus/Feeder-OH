// SQLite GLOB matching, as the original's blocklist uses it (BlocklistDao: `lower(field) glob pattern`).
// A pattern's `*` matches any run of characters, `?` any single one, `[abc]` a set (with `^`/`!` to negate).
// The item's field is lower-cased before matching, so a pattern must be lower-case to match, as in the original.
// Pure text in, a boolean out, so the unit tests drive it directly.

function escapeRegExpChar(c: string): string {
  return '\\^$+?.()|{}[]'.indexOf(c) >= 0 ? '\\' + c : c;
}

/** Compiles a SQLite GLOB pattern into an anchored regular expression. */
export function globToRegExp(pattern: string): RegExp {
  let re = '^';
  let i = 0;
  while (i < pattern.length) {
    const c = pattern.charAt(i);
    if (c === '*') {
      re += '.*';
      i++;
    } else if (c === '?') {
      re += '.';
      i++;
    } else if (c === '[') {
      let j = i + 1;
      let cls = '[';
      if (j < pattern.length && (pattern.charAt(j) === '^' || pattern.charAt(j) === '!')) {
        cls += '^';
        j++;
      }
      let closed = false;
      while (j < pattern.length) {
        const d = pattern.charAt(j);
        if (d === ']') {
          closed = true;
          break;
        }
        cls += d === '\\' ? '\\\\' : d;
        j++;
      }
      if (closed) {
        re += cls + ']';
        i = j + 1;
      } else {
        // An unclosed '[' is a literal one, as SQLite treats it.
        re += '\\[';
        i++;
      }
    } else {
      re += escapeRegExpChar(c);
      i++;
    }
  }
  re += '$';
  return new RegExp(re);
}

/** Whether the lower-cased text matches the pattern. A pattern that will not compile matches nothing. */
export function globMatches(pattern: string, text: string): boolean {
  try {
    return globToRegExp(pattern).test(text.toLowerCase());
  } catch (e) {
    return false;
  }
}

/** Whether any non-empty pattern matches the text. */
export function matchesAny(patterns: string[], text: string): boolean {
  const lower: string = text.toLowerCase();
  for (const p of patterns) {
    if (p.trim() === '') {
      continue;
    }
    try {
      if (globToRegExp(p).test(lower)) {
        return true;
      }
    } catch (e) {
      // A pattern that will not compile is skipped, as the original's GLOB would not match either.
    }
  }
  return false;
}
