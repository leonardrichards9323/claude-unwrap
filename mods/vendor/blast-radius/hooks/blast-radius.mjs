// Copyright 2026 Anthropic PBC
// SPDX-License-Identifier: Apache-2.0
//
// Blast Radius: holds a risky Bash command and shows what it would change.
//
// tool.call (Bash): if the command is risky, work out its blast radius, open a
// pane with Proceed and Cancel, and hold the call until one is pressed.
// ui.render (Pane): draws the report. If the surface won't place the pane (a
// narrow terminal), the same report is drawn in the AbovePrompt band instead.
//
// Holding: a tool.call hook may run for 20 minutes, `$.clock.sleep` included,
// so the hold loop waits on short `$.clock.sleep` calls until a button's
// onPress sets the decision. (Upstream waited on `$.process.run(["sleep"])`,
// which fails on Windows without Git Bash on PATH.)
//
// No one to click: when no surface can show the pane or band, when the last
// prompt came from a phone or the web (Remote Control), or when showing it
// fails, the call is handed to Claude Code's own permission prompt instead,
// through a `tool.check` ask. Where nobody can be asked, that ask is a deny.
//
// Windows: paths in `%VAR%`, `$env:VAR`, `$VAR`, `~` and `C:\` forms are
// expanded and measured with `$.fs`, and PowerShell's Remove-Item (and its
// aliases) with -Recurse or -Force is held like `rm -rf`.
//
// The host reads `on(...)` and `$.noun.method(...)` from source, so they are
// spelled literally, and helpers that take `$` are top-level functions.

const PANE_ID = "blast-radius";
const POLL_MS = 250;
const HOLD_LIMIT_MS = 10 * 60 * 1000;
const QUEUE_LIMIT_MS = 8 * 60 * 1000; // queue + hold stay inside the 20-minute hook budget
const LIST_MAX = 10;
const WALK_MAX = 50000; // entries read when measuring with $.fs, before saying "at least"

// The call being held, or null. One at a time: Bash calls in a turn run in order.
let held = null;
// Calls handed to the permission prompt: tool_use_id (or command) -> the reason shown.
const asks = new Map();
// Where the last prompt came from (prompt.submit's origin kind).
let lastOrigin;
// Origins that mean nobody is at this screen to press Proceed: Remote Control
// (a phone or the web), relays, other sessions, schedules and channels. The
// desktop app's and the terminal's own prompts are not in it.
const AWAY_ORIGINS = new Set([
  "bridge", "projects-relay", "coordinator", "peer", "peer-send-message",
  "channel", "scheduled-trigger", "task-notification", "observer",
]);

const DENY_GUARD = { deny: "Blast Radius could not check this command, so it did not run. Ask the user in chat whether to run it." };

export function register(on) {
  on("prompt.submit", ($, e, next) => {
    lastOrigin = e.origin?.kind;
    return next(e);
  });

  on("tool.call", { tool: "Bash" }, ($, e, next) => hold($, e, next, "bash"))
    .catch(($, e, next) => (next.called ? next(e) : DENY_GUARD));
  on("tool.call", { tool: "PowerShell" }, ($, e, next) => hold($, e, next, "powershell"))
    .catch(($, e, next) => (next.called ? next(e) : DENY_GUARD));

  // The fallback: a call marked in `asks` goes to the person, never past them.
  on("tool.check", { tool: "Bash" }, ($, e, next) => askPerson($, e, next))
    .catch(($, e, next) => (asks.has(askKey(e)) ? { decision: "deny", reason: DENY_GUARD.deny } : next(e)));
  on("tool.check", { tool: "PowerShell" }, ($, e, next) => askPerson($, e, next))
    .catch(($, e, next) => (asks.has(askKey(e)) ? { decision: "deny", reason: DENY_GUARD.deny } : next(e)));

  on("ui.render", { component: "Pane" }, ($, e, next) => {
    if (e.requestId !== PANE_ID || held === null || held.report === null) {
      return next(e);
    }
    return draw($.ui.resolve(e), held);
  });

  on("ui.render", { component: "AbovePrompt" }, ($, e, next) => {
    if (held === null || held.report === null || held.where !== "band") {
      return next(e);
    }
    return draw($.ui.resolve(e), held);
  });
}

// ---- Holding --------------------------------------------------------------

/** The key a call is marked by between its tool.call and its tool.check. */
function askKey(e) {
  return e.tool_use_id ?? `cmd:${String(e.command ?? e.input?.command ?? "")}`;
}

/** Waits one poll, or less if the turn is interrupted (the sleep then rejects). */
async function pause($, next) {
  try {
    await $.clock.sleep(POLL_MS, { signal: next.signal });
  } catch {
    // interrupted: the caller checks next.signal
  }
}

async function askPerson($, e, next) {
  const reason = asks.get(askKey(e));
  const verdict = await next(e);
  if (reason === undefined || verdict.decision === "deny") {
    return verdict; // not ours, or already refused: only ever tighten
  }
  return { decision: "ask", reason };
}

async function hold($, e, next, shell) {
  const risk = classify(String(e.command ?? ""), shell);
  if (risk === null) {
    return next(e);
  }
  // One hold at a time. If another risky call is already held (a subagent's,
  // say), wait until it is answered. `held` is claimed with no await between
  // the check and the claim, so two waiting calls can't both get through.
  const queuedAt = await $.clock.now();
  while (held !== null) {
    if (next.signal.aborted) {
      return { deny: "Blast Radius held this command and did not run it: the turn was interrupted. Do not retry it unless the user asks you to." };
    }
    if ((await $.clock.now()) - queuedAt > QUEUE_LIMIT_MS) {
      return { deny: "Blast Radius held this command and did not run it: another risky command was still waiting for an answer. Ask the user in chat before trying again." };
    }
    await pause($, next);
  }
  const mine = { command: String(e.command), risk, report: null, decision: null, where: "pane" };
  held = mine;

  let opened = { isPlaced: false };
  let decision;
  let summary = risk.label;
  try {
    // Measure where the command will run: the session folder, moved by any
    // `cd dir &&` or `git -C dir` earlier in the same command line.
    const env = await readEnv($);
    const sessionCwd = await $.session.cwd();
    const cwd = risk.dir ? await resolveDir($, sessionCwd, risk.dir, env) : sessionCwd;
    mine.report = cwd === null
      ? { summary: `${risk.label} in ${risk.dir}`, lines: [], note: `Couldn't find the folder ${risk.dir}, so I couldn't measure what this would change.` }
      : await measure($, risk, cwd, env);
    summary = mine.report.summary;

    // Is anyone at a screen to press Proceed? Not when the last prompt came
    // over Remote Control (a phone or the web), or when nothing is attached.
    const surfaces = await $.session.surfaces();
    const isRemote = AWAY_ORIGINS.has(lastOrigin);
    if (isRemote || surfaces.length === 0) {
      mine.decision = "ask";
    } else {
      opened = await $.ui.open({ id: PANE_ID, title: "Blast Radius", focus: true, rows: paneRows(mine.report) });
      if (!opened.isPlaced) {
        if (!surfaces.includes("terminal")) {
          mine.decision = "ask"; // only a terminal draws the band
        }
        mine.where = "band";
      }
      $.ui.invalidate("ui.render");

      const startedAt = await $.clock.now();
      while (mine.decision === null) {
        if (next.signal.aborted) {
          mine.decision = "interrupted";
          break;
        }
        if ((await $.clock.now()) - startedAt > HOLD_LIMIT_MS) {
          mine.decision = "timeout";
          break;
        }
        await pause($, next);
      }
    }
  } catch {
    // The pane could not be shown or held. A person still decides: the
    // permission prompt below, or a deny where nobody can be asked.
    if (mine.decision === null) {
      mine.decision = "ask";
    }
  } finally {
    decision = mine.decision;
    // Close this call's pane before releasing the hold, so the next call's
    // pane can't be the one that gets closed.
    try {
      if (opened.isPlaced) {
        await $.ui.close({ id: PANE_ID });
      }
    } catch {
      // the pane is already gone
    }
    if (held === mine) {
      held = null;
    }
    $.ui.invalidate("ui.render");
  }

  if (decision === "proceed") {
    $.ui.toast("Blast Radius: running it");
    return next(e);
  }
  if (decision === "ask") {
    const key = askKey(e);
    asks.set(key, `Blast Radius: this would ${summary}. Command: ${mine.command.slice(0, 300)}`);
    try {
      return await next(e);
    } finally {
      asks.delete(key);
    }
  }
  const why = {
    cancel: "the user pressed Cancel",
    timeout: "no answer within 10 minutes",
    interrupted: "the turn was interrupted",
  }[decision] ?? "no answer was recorded";
  return {
    deny: `Blast Radius held this command and did not run it: ${why}. It would have: ${summary}. Do not retry it unless the user asks you to.`,
  };
}

// ---- What counts as risky -------------------------------------------------

// sudo options that take a value, so the value isn't read as the command.
const SUDO_VALUE_OPTIONS = new Set(["-u", "-g", "-C", "-D", "-h", "-p", "-r", "-t", "-T", "-U"]);
// Commands that only read, so a bare word "migrate" in them isn't a migration.
const READ_ONLY = new Set(["ls", "cat", "echo", "printf", "grep", "rg", "find", "less", "head", "tail", "cd", "git"]);

/** A folder a later `cd arg` moves to, given the folder so far (null = the session folder). */
function joinDir(dir, arg) {
  if (arg === undefined || isRooted(arg)) {
    return arg ?? "~";
  }
  return dir ? `${dir}/${arg}` : arg;
}

/** Absolute, home-relative or starting with a variable: never joined onto a folder. */
function isRooted(path) {
  return /^(?:~(?:[\\/]|$)|[\\/]|[A-Za-z]:[\\/]|%[A-Za-z_]|\$)/.test(path);
}

/** The first risky segment of a shell command, or null. */
function classify(command, shell = "bash") {
  let dir = null; // where a `cd` earlier on the line moved to; null means the session folder
  const scopes = []; // dir to restore when a ( subshell ) closes
  const pushed = []; // pushd stack, for popd
  for (const raw of command.split(/&&|\|\||;|\||\n/)) {
    const opens = (raw.match(/^\s*\(+/)?.[0].trim().length) ?? 0;
    // Trailing redirects and & don't hide a closing ) : `(cd sub && make) > log`.
    const tail = raw.replace(/(?:\s*(?:\d*>>?|&>>?|<)\s*\S+|\s*&)+\s*$/, "");
    const closes = (tail.match(/\)+\s*$/)?.[0].trim().length) ?? 0;
    for (let k = 0; k < opens; k += 1) {
      scopes.push(dir);
    }
    const risk = classifySegment(raw, dir, pushed, shell);
    if (risk !== null && risk.cd === undefined) {
      return risk;
    }
    if (risk !== null) {
      dir = risk.cd; // a cd, pushd or popd moved the folder
    }
    for (let k = 0; k < closes && scopes.length > 0; k += 1) {
      dir = scopes.pop(); // a cd inside ( ... ) doesn't outlive it
    }
  }
  return null;
}

// Words that can come before the real command without changing what it does.
const PREFIXES = new Set(["command", "exec", "env", "nohup", "time", "then", "do", "else", "!"]);

/** One segment: a risk, { cd } for a folder change, or null. */
function classifySegment(segment, dir, pushed, shell) {
  {
    const words = tokenize(segment.trim().replace(/^[({]+\s*/, "").replace(/\s*[)}]+$/, ""));
    while (words.length > 0 && /^[A-Za-z_][A-Za-z0-9_]*=/.test(words[0])) {
      words.shift(); // leading VAR=value
    }
    if (words[0] === "sudo") {
      words.shift();
      while (words.length > 0 && words[0].startsWith("-")) {
        const option = words.shift();
        if (SUDO_VALUE_OPTIONS.has(option)) {
          words.shift();
        }
      }
    }
    while (words.length > 0 && (PREFIXES.has(words[0]) || /^[A-Za-z_][A-Za-z0-9_]*=/.test(words[0]))) {
      words.shift();
    }
    if (words[0] === "nice") {
      words.shift();
      if (words[0] === "-n") {
        words.splice(0, 2);
      } else if (/^-\d+$/.test(words[0] ?? "")) {
        words.shift();
      }
    }
    const [first, ...args] = words;
    if (first === undefined) {
      return null;
    }
    const cmd = first.replace(/^\\/, ""); // \rm skips aliases; it's still rm
    if (shell === "powershell") {
      const ps = classifyPowerShell(cmd.toLowerCase(), args, dir, pushed);
      if (ps !== undefined) {
        return ps; // a PowerShell cd or Remove-Item, or a harmless Remove-Item (null)
      }
    }
    if (cmd === "cd") {
      return { cd: args[0] === "-" ? "-" : joinDir(dir, args[0]) };
    }
    if (cmd === "pushd") {
      pushed.push(dir);
      return { cd: joinDir(dir, args[0]) };
    }
    if (cmd === "popd") {
      return { cd: pushed.length > 0 ? pushed.pop() : "-" };
    }
    if (cmd === "rm" || cmd.endsWith("/rm")) {
      const flags = args.filter((a) => a.startsWith("-"));
      const recursive = flags.some((f) => f === "--recursive" || (/^-[^-]/.test(f) && /[rR]/.test(f)));
      const force = flags.some((f) => f === "--force" || (/^-[^-]/.test(f) && f.includes("f")));
      if (recursive || force) {
        const targets = args.filter((a) => !a.startsWith("-") || a === "-");
        return { kind: "rm", label: `rm ${flags.join(" ")}`.trim(), targets, dir };
      }
    }
    if (cmd === "git") {
      // Git's own options come before the subcommand; -C moves where it runs.
      let gitDir = dir;
      let i = 0;
      while (i < args.length && args[i].startsWith("-")) {
        if (args[i] === "-C" && i + 1 < args.length) {
          gitDir = joinDir(gitDir, args[i + 1]);
          i += 2;
        } else if (args[i] === "-c" && i + 1 < args.length) {
          i += 2;
        } else {
          i += 1;
        }
      }
      const sub = args[i];
      const rest = args.slice(i + 1);
      if (sub === "reset" && rest.includes("--hard")) {
        return { kind: "git-reset", label: "git reset --hard", args: rest, dir: gitDir };
      }
      if (sub === "clean") {
        return { kind: "git-clean", label: "git clean", args: rest, dir: gitDir };
      }
      if (sub === "push" && rest.some((a) => a === "--force" || a === "-f" || a.startsWith("--force-with-lease") || /^\+/.test(a))) {
        return { kind: "git-push-force", label: "git push --force", args: rest, dir: gitDir };
      }
      const stagedOnly = sub === "restore" && rest.includes("--staged") && !rest.includes("--worktree") && !rest.includes("-W");
      if ((sub === "checkout" || sub === "restore") && rest.includes(".") && !stagedOnly) {
        return { kind: "git-checkout", label: `git ${sub} -- .`, args: rest, dir: gitDir };
      }
    }
    const joined = words.join(" ");
    if (/\balembic\s+upgrade\b/.test(joined)) {
      return { kind: "migrate", tool: "alembic", label: "alembic upgrade", dir };
    }
    if (/\bdb:migrate(?!:status\b)/.test(joined)) {
      return { kind: "migrate", tool: "rails", label: "db:migrate", dir };
    }
    if (/\bprisma\s+migrate\b/.test(joined)) {
      return { kind: "migrate", tool: "prisma", label: "prisma migrate", dir };
    }
    if (/\bmanage\.py\s+migrate\b/.test(joined)) {
      return { kind: "migrate", tool: "django", label: "manage.py migrate", dir };
    }
    if (!READ_ONLY.has(cmd) && args.includes("migrate")) {
      return { kind: "migrate", tool: "unknown", label: "migrate", dir };
    }
  }
  return null;
}

// PowerShell's Remove-Item and the aliases it ships with.
const PS_REMOVE = new Set(["remove-item", "rm", "del", "erase", "ri", "rd", "rmdir"]);
// Remove-Item parameters whose value is a path to delete, and ones whose value is not.
const PS_PATH_PARAMS = ["-path", "-literalpath", "-lp", "-pspath"];
const PS_VALUE_PARAMS = ["-filter", "-include", "-exclude", "-credential", "-stream"];

/** Whether `word` (lowercase, no `:value`) is `param` or a PowerShell prefix of it of at least `min` letters. */
function psParam(word, param, min) {
  return word.length >= min && param.startsWith(word);
}

/**
 * A PowerShell segment: { cd } for Set-Location and Push/Pop-Location, a risk
 * for Remove-Item with -Recurse or -Force, null for a harmless Remove-Item,
 * undefined for anything else (read as in bash: git, migrations).
 */
function classifyPowerShell(cmd, args, dir, pushed) {
  const firstPath = () => {
    for (let i = 0; i < args.length; i += 1) {
      const word = args[i].toLowerCase();
      if (PS_PATH_PARAMS.some((p) => psParam(word, p, 3))) {
        return args[i + 1];
      }
      if (!word.startsWith("-")) {
        return args[i];
      }
    }
    return undefined;
  };
  if (cmd === "set-location" || cmd === "sl" || cmd === "chdir") {
    return { cd: joinDir(dir, firstPath()) };
  }
  if (cmd === "push-location") {
    pushed.push(dir);
    return { cd: joinDir(dir, firstPath()) };
  }
  if (cmd === "pop-location") {
    return { cd: pushed.length > 0 ? pushed.pop() : "-" };
  }
  if (!PS_REMOVE.has(cmd)) {
    return undefined;
  }
  let recursive = false;
  let force = false;
  let whatIf = false;
  const flags = [];
  const targets = [];
  const addTargets = (text) => {
    for (const part of String(text ?? "").split(",")) {
      if (part.trim() !== "") {
        targets.push(part.trim());
      }
    }
  };
  for (let i = 0; i < args.length; i += 1) {
    const a = args[i];
    if (!a.startsWith("-") || a.length === 1) {
      addTargets(a);
      continue;
    }
    const [word, value] = a.toLowerCase().split(":");
    const isOn = value === undefined || value !== "$false";
    if (psParam(word, "-recurse", 2)) {
      recursive = recursive || isOn;
      flags.push(a);
    } else if (psParam(word, "-force", 3)) {
      force = force || isOn;
      flags.push(a);
    } else if (psParam(word, "-whatif", 2)) {
      whatIf = isOn;
    } else if (PS_PATH_PARAMS.some((p) => psParam(word, p, 3))) {
      addTargets(args[i + 1]);
      i += 1;
    } else if (PS_VALUE_PARAMS.some((p) => psParam(word, p, 3))) {
      i += 1;
    } else {
      flags.push(a);
    }
  }
  if (whatIf || !(recursive || force)) {
    return null;
  }
  return { kind: "rm", label: `Remove-Item ${flags.join(" ")}`.trim(), targets, dir };
}

// Resolves a `cd` target to an absolute folder, or null if it doesn't exist.
// The target is passed as an argument, never as source.
const CD_SCRIPT = `unset CDPATH; d="$1"; case "$d" in "~") d="$HOME";; "~/"*) d="$HOME/\${d#\\~/}";; esac; cd -- "$d" 2>/dev/null && pwd -P`;

async function resolveDir($, sessionCwd, dir, env) {
  if (dir === "-") {
    return null; // `cd -` depends on the shell's history
  }
  if (env.isWindows) {
    const path = toAbsolute(expandPath(dir, env), sessionCwd);
    const stat = await $.fs.stat(path).catch(() => null);
    return stat !== null && stat.kind === "dir" ? path : null;
  }
  const run = await $.process.run(["bash", "-c", CD_SCRIPT, "blast-radius", expandPath(dir, env)], { cwd: sessionCwd, timeoutMs: 5000 });
  const out = run.stdout.trim();
  return run.exitCode === 0 && out !== "" ? out : null;
}

// ---- Windows and variable paths -------------------------------------------

/** The variables a path may name, read once per held call. `$.env.get` takes literal names. */
async function readEnv($) {
  const info = await $.session.info().catch(() => ({}));
  const vars = {
    USERPROFILE: await $.env.get("USERPROFILE"),
    HOME: await $.env.get("HOME"),
    TEMP: await $.env.get("TEMP"),
    TMP: await $.env.get("TMP"),
    TMPDIR: await $.env.get("TMPDIR"),
    LOCALAPPDATA: await $.env.get("LOCALAPPDATA"),
    APPDATA: await $.env.get("APPDATA"),
    PROGRAMDATA: await $.env.get("PROGRAMDATA"),
  };
  return { isWindows: info.platform === "windows", vars };
}

/** A variable's value by name, any case, or undefined. */
function lookupVar(env, name) {
  const key = Object.keys(env.vars).find((k) => k.toLowerCase() === name.toLowerCase());
  const value = key === undefined ? undefined : env.vars[key];
  if (value === undefined && env.isWindows && name.toLowerCase() === "home") {
    return env.vars.USERPROFILE; // PowerShell's $HOME
  }
  return value;
}

/**
 * Expands `%VAR%`, `$env:VAR`, `${env:VAR}`, `$VAR`, `${VAR}` and `~`, then on
 * Windows turns Git Bash `/c/...` into `C:/...` and backslashes into slashes.
 * A variable it doesn't know is left as written, so the path won't be found.
 */
function expandPath(path, env) {
  let out = String(path)
    .replace(/%([A-Za-z_][A-Za-z0-9_]*)%/g, (m, name) => lookupVar(env, name) ?? m)
    .replace(/\$\{env:([A-Za-z_][A-Za-z0-9_]*)\}|\$env:([A-Za-z_][A-Za-z0-9_]*)/gi, (m, a, b) => lookupVar(env, a ?? b) ?? m)
    .replace(/\$\{([A-Za-z_][A-Za-z0-9_]*)\}|\$([A-Za-z_][A-Za-z0-9_]*)/g, (m, a, b) => lookupVar(env, a ?? b) ?? m);
  const home = env.isWindows ? (env.vars.USERPROFILE ?? env.vars.HOME) : env.vars.HOME;
  if (home !== undefined && (out === "~" || /^~[\\/]/.test(out))) {
    out = home + out.slice(1);
  }
  if (env.isWindows) {
    out = out.replace(/^\/([A-Za-z])(?=\/|\\|$)/, (m, drive) => `${drive.toUpperCase()}:`).replace(/\\/g, "/");
  }
  return out;
}

/** An expanded path made absolute against `cwd` (Windows form). */
function toAbsolute(path, cwd) {
  if (/^[A-Za-z]:\//.test(path) || path.startsWith("//")) {
    return path;
  }
  const base = String(cwd).replace(/\\/g, "/").replace(/\/+$/, "");
  if (path.startsWith("/")) {
    return `${base.slice(0, 2)}${path}`; // rooted on the current drive
  }
  return `${base}/${path.replace(/^\.\//, "")}`;
}

/** Splits one segment into words, honouring quotes. Good enough to read flags and paths. */
function tokenize(text) {
  const words = [];
  const re = /"((?:[^"\\]|\\.)*)"|'([^']*)'|(\S+)/g;
  let m;
  while ((m = re.exec(text)) !== null) {
    words.push(m[1] ?? m[2] ?? m[3]);
  }
  return words;
}

// ---- Measuring the blast radius -------------------------------------------

/** { summary, lines, note } for the pane. Never throws: a failed read is said, not hidden. */
async function measure($, risk, cwd, env) {
  try {
    if (risk.kind === "rm") {
      return env.isWindows ? await measureRmFs($, risk, cwd, env) : await measureRm($, risk, cwd, env);
    }
    if (risk.kind === "migrate") {
      return await measureMigrations($, risk, cwd);
    }
    return await measureGit($, risk, cwd);
  } catch (error) {
    return { summary: `${risk.label} (could not measure it)`, lines: [], note: `Could not measure: ${String(error?.message ?? error).slice(0, 200)}` };
  }
}

// The paths are passed to bash as arguments, never as source, so nothing in
// them runs. compgen -G expands a glob without command substitution.
const RM_SCRIPT = `
shopt -s nullglob dotglob
paths=()
for p in "$@"; do
  case "$p" in "~"|"~/"*) p="$HOME\${p#\\~}";; esac
  if [[ "$p" == *[*?[]* ]]; then
    while IFS= read -r m; do paths+=("$m"); done < <(compgen -G "$p")
  elif [[ -e "$p" || -L "$p" ]]; then
    paths+=("$p")
  fi
done
if (( \${#paths[@]} == 0 )); then echo "0 0 0"; exit 0; fi
# A relative path gets ./ in front, so find never reads a name like -delete as an action.
for i in "\${!paths[@]}"; do case "\${paths[$i]}" in /*) ;; *) paths[$i]="./\${paths[$i]}";; esac; done
files=$(find "\${paths[@]}" \\( -type f -o -type l \\) 2>/dev/null | wc -l | tr -d ' ')
kb=$(du -skc "\${paths[@]}" 2>/dev/null | tail -n1 | cut -f1)
echo "$files $(( \${kb:-0} * 1024 )) \${#paths[@]}"
find "\${paths[@]}" \\( -type f -o -type l \\) 2>/dev/null | head -n ${LIST_MAX}
`;

async function measureRm($, risk, cwd, env) {
  if (risk.targets.length === 0) {
    return { summary: "rm with no paths", lines: [], note: "No paths to expand." };
  }
  const targets = risk.targets.map((t) => expandPath(t, env));
  const run = await $.process.run(["bash", "-c", RM_SCRIPT, "blast-radius", ...targets], { cwd, timeoutMs: 15000 });
  const [head, ...rest] = run.stdout.split("\n").filter((l) => l !== "");
  const [files, bytes, found] = (head ?? "0 0 0").split(" ").map(Number);
  if (!found) {
    return { summary: `delete nothing: no file matches ${risk.targets.join(" ")}`, lines: [], note: "The paths don't exist, so rm has nothing to remove." };
  }
  if (!files) {
    return { summary: `delete ${found} ${found === 1 ? "path" : "paths"} with no files in ${found === 1 ? "it" : "them"}`, lines: [], note: `Paths: ${risk.targets.join(" ")}` };
  }
  return {
    summary: `delete ${files} ${files === 1 ? "file" : "files"} (about ${size(bytes)})`,
    lines: rest.map((l) => l.replace(/^\.\//, "")),
    more: Math.max(0, files - rest.length),
    note: `Paths: ${risk.targets.join(" ")}`,
  };
}

/** A glob's last segment (`*`, `?`) as a whole-name, case-blind regex, as Windows matches names. */
function globRegex(pattern) {
  const body = pattern.replace(/[.+^${}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\?/g, ".");
  return new RegExp(`^${body}$`, "i");
}

/** Counts files and bytes under one path with $.fs, into `acc`. Missing paths add nothing. */
async function walk($, path, acc) {
  const stat = await $.fs.stat(path).catch(() => null);
  if (stat === null) {
    return;
  }
  acc.found += 1;
  const stack = [{ path, kind: stat.kind, isLink: stat.isLink, size: stat.size }];
  while (stack.length > 0) {
    const item = stack.pop();
    if (item.kind === "dir" && !item.isLink) {
      if (acc.seen >= WALK_MAX) {
        acc.capped = true;
        continue;
      }
      const entries = await $.fs.list(item.path).catch(() => []);
      for (const entry of entries) {
        acc.seen += 1;
        stack.push({ path: `${item.path}/${entry.name}`, kind: entry.kind, isLink: entry.isLink, size: entry.size });
      }
    } else {
      // A file, a link (not followed, as find -type l) or anything else rm removes.
      acc.files += 1;
      acc.bytes += item.size || 0;
      if (acc.lines.length < LIST_MAX) {
        acc.lines.push(item.path);
      }
    }
  }
}

/** measureRm for Windows: no bash, find or du needed. */
async function measureRmFs($, risk, cwd, env) {
  if (risk.targets.length === 0) {
    return { summary: `${risk.label} with no paths`, lines: [], note: "No paths to expand." };
  }
  const acc = { files: 0, bytes: 0, found: 0, seen: 0, lines: [], capped: false };
  const resolved = [];
  for (const target of risk.targets) {
    const path = toAbsolute(expandPath(target, env), cwd);
    resolved.push(path);
    const cut = path.lastIndexOf("/");
    const name = path.slice(cut + 1);
    if (/[*?]/.test(name) && !/[*?]/.test(path.slice(0, cut))) {
      const entries = await $.fs.list(path.slice(0, cut) || "/").catch(() => []);
      const re = globRegex(name);
      for (const entry of entries.filter((en) => re.test(en.name))) {
        await walk($, `${path.slice(0, cut)}/${entry.name}`, acc);
      }
    } else {
      await walk($, path, acc);
    }
  }
  const note = `Paths: ${resolved.join(" ")}`;
  if (!acc.found) {
    return { summary: `delete nothing: no file matches ${risk.targets.join(" ")}`, lines: [], note: `Looked for ${resolved.join(" ")}. The paths don't exist, so there is nothing to remove.` };
  }
  if (!acc.files) {
    return { summary: `delete ${acc.found} ${acc.found === 1 ? "path" : "paths"} with no files in ${acc.found === 1 ? "it" : "them"}`, lines: [], note };
  }
  const atLeast = acc.capped ? "at least " : "";
  return {
    summary: `delete ${atLeast}${acc.files} ${acc.files === 1 ? "file" : "files"} (about ${atLeast}${size(acc.bytes)})`,
    lines: acc.lines,
    more: Math.max(0, acc.files - acc.lines.length),
    note: acc.capped ? `${note}. Stopped counting after ${WALK_MAX} entries.` : note,
  };
}

async function measureGit($, risk, cwd) {
  if (risk.kind === "git-push-force") {
    return await measurePush($, risk, cwd);
  }
  if (risk.kind === "git-clean") {
    const flags = [];
    const paths = [];
    for (let i = 0; i < risk.args.length; i += 1) {
      const a = risk.args[i];
      if (a === "--") {
        paths.push(...risk.args.slice(i + 1));
        break;
      }
      if (a === "-e" || a === "--exclude") {
        flags.push(a, risk.args[i + 1] ?? "");
        i += 1;
      } else if (a.startsWith("--exclude=") || /^-e./.test(a)) {
        flags.push(a);
      } else if (/^-[a-zA-Z]+$/.test(a)) {
        const kept = a.replace(/[finq]/g, ""); // -n is added below; -f, -i and -q would change the dry run
        if (kept !== "-") {
          flags.push(kept);
        }
      } else if (!a.startsWith("-")) {
        paths.push(a);
      }
    }
    const run = await $.process.run(["git", "clean", "-n", ...flags, "--", ...paths], { cwd, timeoutMs: 15000 });
    if (run.exitCode !== 0) {
      return { summary: "git clean (could not dry-run it)", lines: [], note: run.stderr.trim().slice(0, 200) };
    }
    const gone = run.stdout.split("\n").filter((l) => l.startsWith("Would remove ")).map((l) => l.slice(13));
    return {
      summary: gone.length === 0 ? "remove nothing: no untracked files match" : `remove ${gone.length} untracked ${gone.length === 1 ? "path" : "paths"}`,
      lines: gone.slice(0, LIST_MAX),
      more: Math.max(0, gone.length - LIST_MAX),
      note: "From git clean -n. Untracked files are not in git, so they can't be recovered.",
    };
  }
  const status = await $.process.run(["git", "status", "--porcelain"], { cwd, timeoutMs: 15000 });
  if (status.exitCode !== 0) {
    return { summary: `${risk.label} (not a git repo here?)`, lines: [], note: status.stderr.trim().slice(0, 200) };
  }
  const rows = status.stdout.split("\n").filter((l) => l.length > 3 && !l.startsWith("??"));
  // reset --hard drops staged and unstaged changes; checkout -- . drops unstaged ones.
  const lost = risk.kind === "git-reset" ? rows : rows.filter((l) => l[1] !== " ");
  const stat = await $.process.run(["git", "diff", "--shortstat", risk.kind === "git-reset" ? "HEAD" : "--"], { cwd, timeoutMs: 15000 });
  return {
    summary: lost.length === 0 ? "discard nothing: no uncommitted changes" : `discard uncommitted changes in ${lost.length} ${lost.length === 1 ? "file" : "files"}`,
    lines: lost.slice(0, LIST_MAX).map((l) => `${l.slice(0, 2)} ${l.slice(3)}`),
    more: Math.max(0, lost.length - LIST_MAX),
    note: stat.stdout.trim() !== "" ? `${stat.stdout.trim()}. Uncommitted changes can't be recovered.` : "From git status --porcelain.",
  };
}

async function measurePush($, risk, cwd) {
  const positional = risk.args.filter((a) => !a.startsWith("-"));
  const remote = positional[0] ?? "origin";
  // A refspec is src:dst. With no colon, the local branch of the same name is pushed.
  const spec = (positional[1] ?? "").replace(/^\+/, "");
  let [source, branch] = spec.includes(":") ? spec.split(":") : [spec, spec];
  branch = (branch ?? "").replace(/^refs\/heads\//, "");
  if (!branch) {
    const head = await $.process.run(["git", "rev-parse", "--abbrev-ref", "HEAD"], { cwd, timeoutMs: 10000 });
    branch = head.stdout.trim();
    source = "HEAD";
  } else if (branch === "HEAD") {
    // `git push origin HEAD` pushes the current branch to its namesake.
    const head = await $.process.run(["git", "rev-parse", "--abbrev-ref", "HEAD"], { cwd, timeoutMs: 10000 });
    branch = head.stdout.trim();
    source = "HEAD";
  }
  source = source || "HEAD";
  const ref = `${remote}/${branch}`;
  const known = await $.process.run(["git", "rev-parse", "--verify", "--quiet", ref], { cwd, timeoutMs: 10000 });
  if (known.exitCode !== 0) {
    return { summary: `force-push to ${ref}`, lines: [], note: `No local copy of ${ref}, so I can't tell which commits the push would drop. Run git fetch first.` };
  }
  const log = await $.process.run(["git", "log", "--oneline", "--no-decorate", `${source}..${ref}`], { cwd, timeoutMs: 15000 });
  const dropped = log.stdout.split("\n").filter((l) => l !== "");
  return {
    summary: dropped.length === 0 ? `force-push to ${ref}: drops no commits` : `force-push to ${ref}: drops ${dropped.length} ${dropped.length === 1 ? "commit" : "commits"}`,
    lines: dropped.slice(0, LIST_MAX),
    more: Math.max(0, dropped.length - LIST_MAX),
    note: `Commits on ${ref} that ${source} doesn't have, as of the last fetch.`,
  };
}

const MIGRATION_LISTERS = {
  django: { argv: ["python3", "manage.py", "showmigrations", "--plan"], pending: (l) => l.startsWith("[ ]"), strip: (l) => l.slice(4) },
  alembic: { argv: ["alembic", "history", "-r", "current:head"], pending: (l) => l.includes("->"), strip: (l) => l },
  rails: { argv: ["bin/rails", "db:migrate:status"], pending: (l) => /^\s*down\b/.test(l), strip: (l) => l.trim() },
  prisma: { argv: ["npx", "--no-install", "prisma", "migrate", "status"], pending: (l) => /^\s{2}\S/.test(l), strip: (l) => l.trim() },
};

async function measureMigrations($, risk, cwd) {
  const lister = MIGRATION_LISTERS[risk.tool];
  if (lister === undefined) {
    return { summary: "run migrations", lines: [], note: "I can't list the pending migrations for this tool, so the list is not shown." };
  }
  let run;
  try {
    run = await $.process.run(lister.argv, { cwd, timeoutMs: 20000 });
  } catch (error) {
    run = { exitCode: -1, stdout: "", stderr: String(error?.message ?? error) };
  }
  if (run.exitCode !== 0) {
    return { summary: `run ${risk.label}`, lines: [], note: `Couldn't list pending migrations (${lister.argv.join(" ")} failed).` };
  }
  const pending = run.stdout.split("\n").filter(lister.pending).map(lister.strip);
  return {
    summary: pending.length === 0 ? `run ${risk.label}: nothing pending` : `apply ${pending.length} pending ${pending.length === 1 ? "migration" : "migrations"}`,
    lines: pending.slice(0, LIST_MAX),
    more: Math.max(0, pending.length - LIST_MAX),
    note: `From ${lister.argv.join(" ")}.`,
  };
}

function size(bytes) {
  if (!Number.isFinite(bytes) || bytes < 1024) {
    return `${bytes || 0} B`;
  }
  const units = ["KB", "MB", "GB", "TB"];
  let n = bytes;
  let i = -1;
  while (n >= 1024 && i < units.length - 1) {
    n /= 1024;
    i += 1;
  }
  return `${n.toFixed(n < 10 ? 1 : 0)} ${units[i]}`;
}

// ---- Drawing --------------------------------------------------------------

function paneRows(report) {
  return Math.min(24, 9 + report.lines.length + (report.more ? 1 : 0));
}

function draw(t, state) {
  const { Box, Text, Button } = t;
  const { report } = state;
  const list = report.lines.map((line, i) => Text({ key: `l${i}`, children: `  ${line}`, wrap: "truncate-end" }));
  if (report.more) {
    list.push(Text({ key: "more", dimColor: true, children: `  + ${report.more} more` }));
  }
  // The buttons answer the call this pane was drawn for, never whichever one is held now.
  const decide = (choice) => () => {
    if (state.decision === null) {
      state.decision = choice;
    }
  };
  return Box({
    flexDirection: "column",
    borderStyle: "round",
    borderColor: "yellow",
    paddingX: 1,
    children: [
      Text({ key: "title", bold: true, color: "yellow", children: `⚠ Blast Radius · ${state.risk.label}` }),
      Text({ key: "cmd", children: [Text({ dimColor: true, children: "Command  " }), Text({ bold: true, children: state.command })], wrap: "truncate-end" }),
      Text({ key: "sum", children: [Text({ dimColor: true, children: "Would    " }), Text({ color: "red", bold: true, children: report.summary })] }),
      Box({ key: "list", flexDirection: "column", marginTop: 1, children: list }),
      report.note ? Text({ key: "note", dimColor: true, italic: true, children: report.note, wrap: "wrap" }) : null,
      Box({
        key: "buttons",
        marginTop: 1,
        gap: 2,
        children: [
          Button({ key: "proceed", label: "Proceed", hotkey: "1", plain: true, onPress: decide("proceed") }),
          Button({ key: "cancel", label: "Cancel", hotkey: "2", plain: true, autoFocus: true, onPress: decide("cancel") }),
          Text({ key: "hint", dimColor: true, children: "Claude is waiting on your answer" }),
        ],
      }),
    ],
  });
}
