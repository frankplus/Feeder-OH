import { describe, expect, it } from '@ohos/hypium';
import { globMatches, globToRegExp, matchesAny } from '../../../../main/ets/model/Glob';

// The blocklist's matching, as the original's SQLite GLOB does it: `*`, `?` and `[...]` against the
// lower-cased field. The patterns and the fields are the ones the Settings screen and the test feeds use.
export default function globTest() {
  describe('GlobTest', () => {
    it('star_matches_any_run', 0, () => {
      expect(globMatches('fe*er', 'feeder')).assertTrue();
      expect(globMatches('fe*er', 'fe er')).assertTrue();
      expect(globMatches('*correction*', 'correction: the conference date moved again')).assertTrue();
      expect(globMatches('*correction*', 'a quiet week')).assertFalse();
    })

    it('question_matches_one_character', 0, () => {
      expect(globMatches('feed?r', 'feeder')).assertTrue();
      expect(globMatches('feed?r', 'feedr')).assertFalse();
    })

    it('set_matches_one_of_them', 0, () => {
      expect(globMatches('[abc]at', 'bat')).assertTrue();
      expect(globMatches('[abc]at', 'cat')).assertTrue();
      expect(globMatches('[abc]at', 'hat')).assertFalse();
      expect(globMatches('[^abc]at', 'hat')).assertTrue();
    })

    it('matching_is_case_insensitive_on_the_field', 0, () => {
      // The field is lower-cased before matching, so a lower-case pattern matches a title with capitals.
      expect(globMatches('openharmony*', 'OpenHarmony 5.0 ships with a new ArkUI renderer')).assertTrue();
      expect(globMatches('OPENHARMONY*', 'OpenHarmony 5.0 ships')).assertFalse();
    })

    it('a_literal_pattern_matches_exactly', 0, () => {
      expect(globMatches('episode 1*', 'Episode 1: Why feeds still matter')).assertTrue();
      expect(globMatches('episode 1*', 'Episode 2: Reading on a small screen')).assertFalse();
    })

    it('matches_any_skips_empty_patterns', 0, () => {
      expect(matchesAny(['', 'correction*'], 'Correction: the date moved')).assertTrue();
      expect(matchesAny(['', '  '], 'anything')).assertFalse();
      expect(matchesAny([], 'anything')).assertFalse();
    })

    it('a_pattern_that_will_not_compile_matches_nothing', 0, () => {
      // An unclosed '[' is a literal one, as SQLite treats it: it matches a '[' in the text, not everything.
      expect(globMatches('[', '[')).assertTrue();
      expect(globMatches('[', 'no bracket here')).assertFalse();
    })

    it('the_regex_is_anchored', 0, () => {
      const re = globToRegExp('abc');
      expect(re.test('abc')).assertTrue();
      expect(re.test('xabc')).assertFalse();
      expect(re.test('abcx')).assertFalse();
    })
  })
}
