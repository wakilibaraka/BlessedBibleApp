'use strict';

// Checks for the one parser. Run with:
//   node --test .opencode/plugins/ponytail-frontmatter.test.cjs
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const { parseCommandFile } = require('./ponytail-frontmatter.cjs');

function writeCommand(content) {
  const file = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'ponytail-')), 'cmd.md');
  fs.writeFileSync(file, content);
  return file;
}

test('a quoted description loses its quotes', () => {
  const parsed = parseCommandFile(writeCommand('---\ndescription: "Harvest shortcut: comments"\n---\n\nBody text.\n'));
  assert.strictEqual(parsed.description, 'Harvest shortcut: comments');
  assert.strictEqual(parsed.template, 'Body text.');
});

test('a plain description and CRLF endings are read', () => {
  const parsed = parseCommandFile(writeCommand('---\r\ndescription: Switch level\r\n---\r\n\r\nSwitch to $ARGUMENTS mode.\r\n'));
  assert.strictEqual(parsed.description, 'Switch level');
  assert.strictEqual(parsed.template, 'Switch to $ARGUMENTS mode.');
});

test('a file without frontmatter is skipped', () => {
  assert.strictEqual(parseCommandFile(writeCommand('# No frontmatter\n')), null);
});
