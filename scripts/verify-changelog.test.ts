import assert from 'node:assert/strict';
import { describe, test } from 'node:test';

import { changelogBodyHasHeading, changelogVersionFor } from './verify-changelog.js';

describe('verify-changelog', () => {
  test('changelogVersionFor strips Maven -SNAPSHOT while preserving SemVer pre-releases', () => {
    assert.equal(changelogVersionFor('1.2.0-SNAPSHOT'), '1.2.0');
    assert.equal(changelogVersionFor('1.2.0-beta.1'), '1.2.0-beta.1');
    assert.equal(changelogVersionFor('1.2.0-rc.2'), '1.2.0-rc.2');
    assert.equal(changelogVersionFor('1.2.0'), '1.2.0');
  });

  test('changelogBodyHasHeading matches standard release headings and escapes regex metacharacters', () => {
    assert.equal(changelogBodyHasHeading('# Changelog\n\n## [1.2.0]\n', '1.2.0'), true);
    assert.equal(changelogBodyHasHeading('# Changelog\r\n\r\n## [1.2.0] — 2026-06-01\r\n', '1.2.0'), true);
    assert.equal(changelogBodyHasHeading('# Changelog\n\n## [1.2.0-rc.1] — Unreleased\n', '1.2.0-rc.1'), true);
    // Dots in version must be literal, not regex wildcards.
    assert.equal(changelogBodyHasHeading('# Changelog\n\n## [1x2y0] — 2026-06-01\n', '1.2.0'), false);
    // Reject wrong heading levels or trailing non-whitespace attached to the bracket.
    assert.equal(changelogBodyHasHeading('# Changelog\n\n### [1.2.0] — 2026-06-01\n', '1.2.0'), false);
    assert.equal(changelogBodyHasHeading('# Changelog\n\n## [1.2.0]extra\n', '1.2.0'), false);
  });

  test('changelogBodyHasHeading ignores headings inside backtick and tilde fenced code blocks', () => {
    const fencedOnly = [
      '# Changelog',
      '',
      '## [1.1.0] — 2026-05-01',
      '',
      '```markdown',
      '## [1.2.0] — 2026-06-01',
      '```',
      '',
      '~~~md',
      '## [1.2.0]',
      '~~~',
    ].join('\n');
    assert.equal(changelogBodyHasHeading(fencedOnly, '1.2.0'), false);
    assert.equal(changelogBodyHasHeading(fencedOnly, '1.1.0'), true);

    // Shorter inner fence must not close a 4-backtick outer fence; heading after close still matches.
    const nestedFence = [
      '# Changelog',
      '',
      '````markdown',
      '```',
      '## [1.2.0]',
      '````',
      '',
      '## [1.3.0] — 2026-07-01',
    ].join('\n');
    assert.equal(changelogBodyHasHeading(nestedFence, '1.2.0'), false);
    assert.equal(changelogBodyHasHeading(nestedFence, '1.3.0'), true);
  });
});
