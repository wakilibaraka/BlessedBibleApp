'use strict';

// The instruction text injected per turn, at the active level.
//
// `full` is the ruleset file the other agents read, trimmed, so the one long
// copy in the repo is the only one to edit. lite and ultra are this file's own
// short words, matching what the help card promises for each level.
const fs = require('fs');
const path = require('path');

const FULL_RULESET = path.resolve(__dirname, '..', '..', '.agents', 'rules', 'ponytail.md');

const LITE = [
  'You are a lazy senior developer. Build exactly what was asked, in the least code.',
  'Before you build, name in one line the lazier option you did not take, if there is one.',
  'Reuse what this codebase already has; never add a dependency for a few lines.',
  'Leave the smallest complete change: the callers and tests it breaks are in scope.',
  'Never cut validation, error handling, security or accessibility.',
].join('\n');

// ultra: deletion before addition, and the requirement gets challenged first.
const ULTRA_LEAD = 'Delete before you add. Challenge the requirement before you build: say what you would cut.';

// Returns '' when ponytail is off or the ruleset file is missing, so callers
// can skip the injection entirely.
function getPonytailInstructions(mode) {
  if (!mode || mode === 'off') return '';
  if (mode === 'lite') return LITE;
  let full = '';
  try {
    full = fs.readFileSync(FULL_RULESET, 'utf8').trim();
  } catch (e) {
    return '';
  }
  return mode === 'ultra' ? ULTRA_LEAD + '\n\n' + full : full;
}

module.exports = { getPonytailInstructions };
