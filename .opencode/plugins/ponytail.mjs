// ponytail — OpenCode plugin.
//
// Injects the ponytail ruleset into every chat's system prompt at the active
// intensity, persists /ponytail mode switches, and registers the /ponytail
// commands. The ruleset text is read from `.agents/rules/ponytail.md`, so every
// agent reads one copy to edit.
//
// OpenCode loads this as a server plugin — add it to your opencode.json:
//   { "plugins": ["@dietrichgebert/ponytail"] }
//
// One default export serves both plugin APIs: V2 reads `id` + `setup`, V1 calls
// `server()`.

import { createRequire } from 'node:module';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

// The helpers beside this file are CommonJS; bridge to them from this ES module.
const require = createRequire(import.meta.url);
const { getPonytailInstructions } = require('./ponytail-instructions.cjs');
const { getDefaultMode, normalizeMode, writeDefaultMode } = require('./ponytail-config.cjs');
const { parseCommandFile } = require('./ponytail-frontmatter.cjs');

// OpenCode has no flag-file convention of its own; keep mode beside its config.
// Shared with the V1 path, so a level set under either API is read by both.
const statePath = path.join(
  process.env.XDG_CONFIG_HOME || path.join(os.homedir(), '.config'),
  'opencode',
  '.ponytail-active',
);

function readMode() {
  try {
    // review is a one-shot command, never a level; an old saved review falls back.
    return normalizeMode(fs.readFileSync(statePath, 'utf8')) || getDefaultMode();
  } catch (e) {
    return getDefaultMode();
  }
}

function writeMode(mode) {
  fs.mkdirSync(path.dirname(statePath), { recursive: true });
  fs.writeFileSync(statePath, mode);
}

// `off` is persisted like any mode; the injection reads it and stays silent.
// An unrecognized level leaves the current one alone. The write lands before
// the next turn's injection, not the current one — good enough; switch to a
// synchronous store if same-turn switching ever matters.
function persistMode(args) {
  const wanted = String(args == null ? '' : args).trim();
  // `/ponytail default <level>` saves the default for new sessions.
  const [first, second] = wanted.toLowerCase().split(/\s+/);
  if (first === 'default') {
    const saved = writeDefaultMode(second);
    if (saved) console.log('ponytail default ' + saved);
    return;
  }
  // Bare /ponytail switches ponytail on, or keeps the level when it already is.
  if (!wanted && readMode() !== 'off') return;
  const mode = wanted ? normalizeMode(wanted) : (getDefaultMode() === 'off' ? 'full' : getDefaultMode());
  if (!mode) return;
  writeMode(mode);
  console.log('ponytail ' + mode);
}

// V2 has no `config` hook: the domains that own these definitions own them now,
// so the command files are read once here and handed to the transforms that
// register them. `.opencode/command/` is the directory OpenCode reads too.
function readCommands() {
  const dir = path.join(__dirname, '..', 'command');
  try {
    return fs.readdirSync(dir)
      .filter((file) => file.endsWith('.md'))
      .map((file) => {
        const parsed = parseCommandFile(path.join(dir, file));
        return parsed && { name: path.basename(file, '.md'), ...parsed };
      })
      .filter(Boolean);
  } catch (e) {
    return [];
  }
}

// Templates without $ARGUMENTS would drop what the user typed after the
// command (/ponytail-review feature/login), so append it instead.
function withArguments(template, input) {
  const text = String(input == null ? '' : input);
  if (template.includes('$ARGUMENTS')) return template.replaceAll('$ARGUMENTS', text);
  return text.trim() ? template + '\n\n' + text.trim() : template;
}

export default {
  id: 'ponytail',

  async setup(ctx) {
    const commands = readCommands();

    await ctx.command.transform((editor) => {
      for (const command of commands) {
        editor.add({
          name: command.name,
          description: command.description,
          execute: async ({ sessionID, prompt, delivery }) => {
            if (command.name === 'ponytail') persistMode(prompt.text);
            const withoutMentions = (items) => items?.map(({ mention, ...item }) => item);
            await ctx.session.prompt({
              ...prompt,
              sessionID,
              text: withArguments(command.template, prompt.text),
              files: withoutMentions(prompt.files),
              agents: withoutMentions(prompt.agents),
              skills: withoutMentions(prompt.skills),
              delivery,
            });
          },
        });
      }
    });

    // Append the ruleset to the system prompt every turn. V2 hands over owned
    // system parts, so push one instead of rewriting the tail of another.
    // Summary compaction runs its own hook with the same event shape; without
    // it the compaction request misses the ruleset and the provider prompt cache.
    const addRuleset = (event) => {
      const instructions = getPonytailInstructions(readMode());
      if (!instructions) return;
      event.system.push({ type: 'text', text: instructions });
    };
    await ctx.session.hook('context', addRuleset);
    await ctx.session.hook('compaction', addRuleset);
  },

  // OpenCode V1: same behaviors, as hooks on the V1 hook names.
  async server({ client } = {}) {
    const log = (level, message) => {
      try { client && client.app && client.app.log({ body: { service: 'ponytail', level, message } }); } catch (e) {}
    };

    return {
      // Register the slash commands from `.opencode/command/`.
      config: async (config) => {
        if (!config.command) config.command = {};
        for (const command of readCommands()) {
          config.command[command.name] = { description: command.description, template: command.template };
        }
      },

      'experimental.chat.system.transform': async (_input, output) => {
        const instructions = getPonytailInstructions(readMode());
        if (!instructions) return;
        if (output.system.length > 0) {
          output.system[output.system.length - 1] += '\n\n' + instructions;
        } else {
          output.system.push(instructions);
        }
      },

      'command.execute.before': async (input) => {
        if (!input || input.command !== 'ponytail') return;
        persistMode(input.arguments);
        log('info', 'ponytail ' + readMode());
      },
    };
  },
};
