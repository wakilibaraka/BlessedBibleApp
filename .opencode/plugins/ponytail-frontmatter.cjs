'use strict';

// ponytail command-file frontmatter reader.
//
// In its own module so the plugin module's only top-level export is the plugin
// definition itself: OpenCode's legacy plugin loader treats every function
// exported from a plugin module as a plugin, and handing the parser a plugin
// context threw "path must be a string or a file descriptor".
//
// Only what the shipped command files use is read: a flat `description:` line.
// Nested YAML or anchors are the upgrade path, if a command ever needs them.

function parseCommandFile(filePath) {
  const fs = require('fs');
  const content = fs.readFileSync(filePath, 'utf8');
  // Tolerate CRLF: a Windows checkout (autocrlf) delivers \r\n, npm ships \n.
  const match = content.match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n([\s\S]*)$/);
  if (!match) return null;
  const description = match[1].match(/description:\s*(.+)/)?.[1];
  return { description: unquote(description), template: match[2].trim() };
}

// A quoted value keeps its quote marks otherwise: ponytail-debt.md writes
// `description: "Harvest shortcut: ..."`, and the command list showed both.
function unquote(value) {
  if (value === undefined) return undefined;
  const trimmed = value.trim();
  const quoted = /^(['"])([\s\S]*)\1$/.exec(trimmed);
  return quoted ? quoted[2] : trimmed;
}

module.exports = { parseCommandFile };
