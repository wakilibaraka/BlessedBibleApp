'use strict';

// ponytail levels: what a level name means, and the saved default for new
// sessions. In its own module for the reason in the frontmatter reader:
// OpenCode's legacy plugin loader treats every function exported from a plugin
// module as a plugin.
const fs = require('fs');
const os = require('os');
const path = require('path');

const MODES = ['off', 'lite', 'full', 'ultra'];

// What people type after /ponytail, from the help card.
const ALIASES = { stop: 'off', normal: 'off', none: 'off', minimal: 'lite', on: 'full', max: 'ultra' };

// The path the help card documents, %APPDATA% on Windows.
function configDir() {
  if (process.platform === 'win32' && process.env.APPDATA) return path.join(process.env.APPDATA, 'ponytail');
  return path.join(process.env.XDG_CONFIG_HOME || path.join(os.homedir(), '.config'), 'ponytail');
}

function configPath() {
  return path.join(configDir(), 'config.json');
}

// First word only, so "normal mode" and "ultra please" work. Unknown -> null.
function normalizeMode(value) {
  const word = String(value == null ? '' : value).trim().toLowerCase().split(/\s+/)[0];
  if (!word) return null;
  const mode = ALIASES[word] || word;
  return MODES.includes(mode) ? mode : null;
}

// Resolution order: env var, then config file, then full.
function getDefaultMode() {
  const fromEnv = normalizeMode(process.env.PONYTAIL_DEFAULT_MODE);
  if (fromEnv) return fromEnv;
  try {
    const saved = JSON.parse(fs.readFileSync(configPath(), 'utf8'));
    return normalizeMode(saved && saved.defaultMode) || 'full';
  } catch (e) {
    return 'full';
  }
}

// Returns the saved level, or null when the argument is not a level.
function writeDefaultMode(value) {
  const mode = normalizeMode(value);
  if (!mode) return null;
  let config = {};
  try {
    const saved = JSON.parse(fs.readFileSync(configPath(), 'utf8'));
    if (saved && typeof saved === 'object' && !Array.isArray(saved)) config = saved;
  } catch (e) {
    // No config yet, or not JSON: start from an empty one.
  }
  config.defaultMode = mode;
  fs.mkdirSync(configDir(), { recursive: true });
  fs.writeFileSync(configPath(), JSON.stringify(config, null, 2) + '\n');
  return mode;
}

module.exports = { normalizeMode, getDefaultMode, writeDefaultMode };
