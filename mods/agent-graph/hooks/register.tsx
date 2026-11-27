import { atom, read, update } from 'claude-code'
import type { AgentSpawnInput, AgentSpawnResult, EngineInterface, Register, Timer } from 'claude-code'

import type { AgentNode, AgentState } from '../types'

// Live "Agents" pane: one node per subagent this session spawned, grouped into
// parallel batches (spawns from one loop within BATCH_MS of each other), nested
// under the agent that spawned them. No model calls; one 1 s ticker that only
// runs while an agent runs or the pane is shown.

const PANE = 'agent-graph'
const TITLE = 'Agents'
const BATCH_MS = 2500
const COLLAPSE_AT = 12

const nodes = atom({ plugin: 'agent-graph', key: 'nodes' } as const, [] as AgentNode[], { shape: 'nodes-1' })
const now = atom({ plugin: 'agent-graph', key: 'now' } as const, 0)
const isHidden = atom({ plugin: 'agent-graph', key: 'isHidden' } as const, false)
const rootModel = atom({ plugin: 'agent-graph', key: 'rootModel' } as const, '')

const COMMANDS = [
  { name: 'agents-graph', description: 'Show or hide the live Agents pane (/agents-graph show | hide)' },
  { name: 'agents-clear', description: 'Clear finished agents from the Agents pane' },
]

// ---------- drawing helpers (pure) ----------
type Seg = { t: string; c?: string; b?: boolean; d?: boolean }
type Line = Seg[]

const PALETTE = ['claude', 'suggestion', 'merged', 'autoAccept', 'planMode', 'remember', 'warning', 'success']
const SPIN = '⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
const CIRC = '①②③④⑤⑥⑦⑧⑨⑩⑪⑫⑬⑭⑮⑯⑰⑱⑲⑳'
const FACES = ['(•‿•)', '(•‿•)', '(-‿-)', '(•‿•)', '(•ᴗ•)', '(•‿•)']
const ZZ = ['z  ', 'zZ ', 'zZz', ' Zz', '  z', '   ']

// Robot heads by purpose: [open eyes, blink], matched on the agent's description and type.
const BOTS: [RegExp, string, string][] = [
  [/secur|attack|adversar|vet|threat/i, '[▀_▀]', '[▄_▄]'],
  [/review|audit|critique/i, '[◉_◉]', '[◉_-]'],
  [/test|verif|check|qa/i, '{✓_✓}', '{-_-}'],
  [/research|search|explore|find|learn from|video|web/i, '[◔.◔]', '[◑.◑]'],
  [/design|ui|theme|mock|look|visual/i, '(✿ᴗ✿)', '(✿‿✿)'],
  [/fix|debug|repair|bug/i, '[×_o]', '[o_×]'],
  [/plan|spec|architect|grill/i, '[°⌂°]', '[-⌂-]'],
  [/merge|ship|release|sync|deploy/i, '<▸_▸>', '<▹_▹>'],
  [/learn|lesson|retro|signal/i, '(°◡°)', '(ᵔ◡ᵔ)'],
  [/doc|write|archive|adr|skill|record/i, '[¬_¬]', '[¬‿¬]'],
  [/build|ticket|implement|code|graph/i, '[■_■]', '[□_□]'],
]
const DEFAULT_BOT: [string, string] = ['[•_•]', '[-_-]']

const avatar = (n: AgentNode, frame: number, color: string): Seg => {
  const text = `${n.desc} ${n.type}`
  const hit = BOTS.find(b => b[0].test(text))
  const open = hit ? hit[1] : DEFAULT_BOT[0]
  const shut = hit ? hit[2] : DEFAULT_BOT[1]
  if (n.state === 'failed') return { t: '[x_x]', c: 'error' }
  if (n.state === 'stopped') return { t: '[-_-]', c: 'warning' }
  if (n.state === 'done') return { t: open, c: 'subtle', d: true }
  if (n.state === 'idle') return { t: shut, c: 'inactive' }
  return { t: frame % 5 === 4 ? shut : open, c: color, b: true }
}

const isLive = (n: AgentNode) => n.state === 'running' || n.state === 'idle'
const len = (l: Line) => l.reduce((a, s) => a + s.t.length, 0)
const fit = (s: string, n: number) => (n <= 0 ? '' : s.length <= n ? s : n === 1 ? '…' : `${s.slice(0, n - 1)}…`)
const num = (i: number) => (i < CIRC.length ? CIRC.charAt(i) : `#${i + 1}`)
const colorOf = (i: number) => PALETTE[i % PALETTE.length] ?? 'claude'

const busy = (n: AgentNode, t: number) => n.busyMs + (n.state === 'running' ? Math.max(0, t - n.runStart) : 0)

const dur = (ms: number) => {
  const s = Math.max(0, Math.floor(ms / 1000))
  if (s < 60) return `${s}s`
  const m = Math.floor(s / 60)
  if (m < 60) return `${m}m${String(s % 60).padStart(2, '0')}s`
  return `${Math.floor(m / 60)}h${String(m % 60).padStart(2, '0')}m`
}

const shortModel = (m?: string) => {
  if (!m) return ''
  const hit = /(opus|sonnet|haiku|fable)[-_ ]?(\d+)?(?:[-_.](\d{1,2})(?!\d))?/i.exec(m)
  if (!hit) return fit(m, 10)
  return [(hit[1] ?? '').toLowerCase(), hit[2] ? (hit[3] ? `${hit[2]}.${hit[3]}` : hit[2]) : ''].filter(Boolean).join(' ')
}

const icon = (n: AgentNode, frame: number, color: string): Seg => {
  if (n.state === 'running') return { t: SPIN.charAt(frame % SPIN.length), c: color, b: true }
  if (n.state === 'idle') return { t: '◌', c: 'inactive' }
  if (n.state === 'done') return { t: '✓', c: 'success', b: true }
  if (n.state === 'failed') return { t: '✗', c: 'error', b: true }
  return { t: '■', c: 'warning' }
}

const ants = (w: number, frame: number, color: string): Seg => {
  let s = ''
  for (let i = 0; i < w; i++) s += (i + frame) % 3 === 0 ? '▰' : '▱'
  return { t: s, c: color }
}

// One row: left segments, then the right text flush right.
const row = (left: Line, right: Seg | undefined, W: number): Line => {
  const r = right ? right.t.length + 1 : 0
  const room = W - r
  const out: Line = []
  let used = 0
  for (const s of left) {
    if (used >= room) break
    const t = fit(s.t, room - used)
    out.push({ ...s, t })
    used += t.length
  }
  if (right) out.push({ t: ' '.repeat(Math.max(1, W - used - right.t.length)) }, right)
  return out
}

const tally = (list: AgentNode[]) => {
  const c = { running: 0, done: 0, failed: 0, stopped: 0, idle: 0 }
  for (const n of list) c[n.state] += 1
  return c
}

type Ctx = { all: AgentNode[]; ids: Set<string>; t: number; frame: number; W: number; collapse: boolean; meta: boolean }

const childrenOf = (ctx: Ctx, parent: string | undefined) =>
  ctx.all.filter(n => (n.parent !== undefined && ctx.ids.has(n.parent) ? n.parent : undefined) === parent)

const batchesOf = (list: AgentNode[]) => {
  const order: string[] = []
  const by: Record<string, AgentNode[]> = {}
  for (const n of [...list].sort((a, b) => a.spawnedAt - b.spawnedAt)) {
    const got = by[n.batch]
    if (got === undefined) {
      by[n.batch] = [n]
      order.push(n.batch)
    } else got.push(n)
  }
  return order.map(k => by[k] ?? [])
}

const nodeLines = (ctx: Ctx, n: AgentNode, idx: number, lead: Line, cont: string): Line[] => {
  const color = colorOf(idx)
  const out: Line[] = []
  const el: Seg = { t: dur(busy(n, ctx.t)), c: n.state === 'running' ? color : 'subtle', b: n.state === 'running' }
  out.push(row([...lead, icon(n, ctx.frame, color), { t: ' ' }, avatar(n, ctx.frame, color), { t: ' ' }, { t: n.desc || n.type, d: !isLive(n) }], el, ctx.W))
  if (n.state === 'running' || ctx.meta) {
    const bits = [n.type, shortModel(n.model), n.isBackground ? 'bg' : '', n.isFork ? 'fork' : ''].filter(Boolean).join('·')
    const head: Line = [{ t: cont, c: 'subtle' }, { t: '  ' }, { t: bits, c: 'subtle', d: true }]
    const room = ctx.W - len(head) - 1
    if (n.state === 'running' && room >= 4) out.push([...head, { t: ' ' }, ants(Math.min(12, room), ctx.frame, color)])
    else out.push(row(head, undefined, ctx.W))
  }
  // Nested spawns: the agent's own batches under it.
  out.push(...loopLines(ctx, n.id, `${cont}  `))
  return out
}

const loopLines = (ctx: Ctx, parent: string | undefined, prefix: string): Line[] => {
  const kids = childrenOf(ctx, parent)
  const batches = batchesOf(kids)
  const out: Line[] = []
  batches.forEach((b, bi) => {
    const first = b[0]
    if (first === undefined) return
    const last = bi === batches.length - 1
    const tee = last ? '└' : '├'
    const trunk = prefix + (last ? '  ' : '│ ')
    const c = tally(b)
    const isOver = c.running + c.idle === 0
    const span = Math.max(...b.map(n => (n.endedAt ?? ctx.t))) - Math.min(...b.map(n => n.spawnedAt))
    const idx = ctx.all.indexOf(first)
    if (isOver && ctx.collapse) {
      const marks: Line = [
        { t: `${c.done ? `✓${c.done}` : ''}`, c: 'success' },
        { t: `${c.failed ? ` ✗${c.failed}` : ''}`, c: 'error' },
        { t: `${c.stopped ? ` ■${c.stopped}` : ''}`, c: 'warning' },
      ]
      const label = b.length > 1 ? ` · ${b.length} agents` : ` ${first.desc}`
      out.push(row([{ t: `${prefix}${tee}─ `, c: 'subtle' }, { t: `${num(bi)} `, c: colorOf(idx) }, ...marks, { t: label, d: true }], { t: dur(span), c: 'subtle' }, ctx.W))
      return
    }
    if (b.length === 1) {
      out.push(...nodeLines(ctx, first, idx, [{ t: `${prefix}${tee}─`, c: 'subtle' }, { t: num(bi), c: colorOf(idx), b: true }, { t: ' ' }], `${trunk}  `))
      return
    }
    const bc = colorOf(idx)
    out.push(row([{ t: `${prefix}${tee}─`, c: 'subtle' }, { t: '┬', c: bc, b: true }, { t: ` ${num(bi)} `, c: bc, b: true }, { t: `${b.length} in parallel`, c: bc }], { t: dur(span), c: 'subtle' }, ctx.W))
    b.forEach(n => {
      out.push(...nodeLines(ctx, n, ctx.all.indexOf(n), [{ t: trunk, c: 'subtle' }, { t: '├─ ', c: bc }], `${trunk}│`))
    })
    const live = c.running + c.idle
    const join: Line = isOver
      ? [{ t: trunk, c: 'subtle' }, { t: '└─◆ ', c: bc, b: true }, { t: 'joined ', d: true }, { t: c.done ? `✓${c.done} ` : '', c: 'success' }, { t: c.failed ? `✗${c.failed} ` : '', c: 'error' }, { t: c.stopped ? `■${c.stopped}` : '', c: 'warning' }]
      : [{ t: trunk, c: 'subtle' }, { t: '└┄', c: bc }, { t: '┄┄'.slice(0, 1 + (ctx.frame % 2)), c: bc }, { t: ` ${b.length - live}/${b.length} back`, d: true }, { t: '.'.repeat(1 + (ctx.frame % 3)), c: bc }]
    out.push(join)
  })
  return out
}

const header = (list: AgentNode[], t: number, frame: number, W: number): Line[] => {
  const c = tally(list)
  const mins = list.reduce((a, n) => a + busy(n, t), 0) / 60000
  const star = c.running ? '✦✧'.charAt(frame % 2) : '✦'
  const top = row(
    [
      { t: `${star} `, c: 'claude', b: true },
      { t: 'AGENTS ', c: 'claude', b: true },
      { t: `${c.running ? SPIN.charAt(frame % SPIN.length) : '·'}${c.running} `, c: 'suggestion', b: c.running > 0 },
      { t: `✓${c.done} `, c: 'success' },
      { t: `✗${c.failed + c.stopped}`, c: c.failed + c.stopped ? 'error' : 'subtle' },
    ],
    { t: `Σ${mins < 10 ? mins.toFixed(1) : Math.round(mins)} agent-min`, c: 'subtle' },
    W,
  )
  // A rainbow rule that drifts while anything runs.
  const rule: Line = []
  const shift = c.running ? frame : 0
  for (let i = 0; i < W; i += 3) rule.push({ t: '━━━'.slice(0, Math.min(3, W - i)), c: colorOf(Math.floor(i / 3) + shift) })
  return [top, rule]
}

const idleArt = (frame: number, W: number, hasAny: boolean): Line[] => {
  const face = FACES[frame % FACES.length] ?? ''
  const zz = ZZ[frame % ZZ.length] ?? ''
  const w = Math.max(6, W - 4)
  const comet = '░▒▓█▓▒░'
  const pos = (frame % (w + comet.length)) - comet.length
  let scan = ''
  for (let i = 0; i < w; i++) {
    const k = i - pos
    scan += k >= 0 && k < comet.length ? comet.charAt(k) : i % 4 === 0 ? '·' : ' '
  }
  return [
    [{ t: '   ' }, { t: face, c: 'claude', b: true }, { t: ` ${zz} `, c: 'suggestion' }, { t: hasAny ? 'all quiet' : 'no agents yet', d: true }],
    [{ t: '   ' }, { t: scan, c: colorOf(Math.floor(frame / 2)) }],
  ]
}

const buildLines = (list: AgentNode[], model: string, t: number, frame: number, W: number, rows: number | undefined): Line[] => {
  const head = header(list, t, frame, W)
  const c = tally(list)
  const rootLive = c.running > 0
  const root: Line = [{ t: rootLive ? '◉◎'.charAt(frame % 2) : '◉', c: 'claude', b: true }, { t: ' main', b: true }, { t: model ? ` · ${shortModel(model)}` : '', c: 'subtle' }]
  const ids = new Set(list.map(n => n.id))
  const make = (collapse: boolean) => {
    const ctx: Ctx = { all: list, ids, t, frame, W, collapse, meta: !collapse && list.length <= 8 }
    const tree = loopLines(ctx, undefined, '')
    const tail = c.running === 0 ? idleArt(frame, W, list.length > 0) : []
    return [...head, root, ...(tree.length ? [[{ t: '│', c: 'subtle' }] as Line] : []), ...tree, ...tail]
  }
  let lines = make(list.length >= COLLAPSE_AT)
  if (rows !== undefined && rows > 4 && lines.length > rows) lines = make(true)
  if (rows !== undefined && rows > 4 && lines.length > rows) {
    const keep = rows - head.length - 1
    const dropped = lines.length - head.length - keep
    lines = [...head, [{ t: `  ⋯ ${dropped} earlier rows`, d: true }], ...lines.slice(lines.length - keep)]
  }
  return lines
}

const glanceLines = (list: AgentNode[], t: number, frame: number, W: number): Line[] => {
  const head = header(list, t, frame, W)
  const live = list.filter(n => n.state === 'running').slice(-3)
  const body = live.map(n => row([icon(n, frame, colorOf(list.indexOf(n))), { t: ` ${n.desc}` }], { t: dur(busy(n, t)), c: 'subtle' }, W))
  return [...head, ...(body.length ? body : idleArt(frame, W, list.length > 0).slice(0, 1))]
}

// ---------- engine helpers (take $, so top level) ----------
let ticker: Timer | undefined
let ticks = 0

async function openPane($: EngineInterface) {
  if (await read($, isHidden)) return
  try {
    await $.ui.open({ id: PANE, title: TITLE, columns: 42 })
  } catch {
    // "no surface" and the like: session.attach opens it again.
  }
}

async function isPaneShown($: EngineInterface) {
  try {
    return (await $.ui.panes()).some(p => p.id === PANE && p.isShown)
  } catch {
    return false
  }
}

async function reconcile($: EngineInterface) {
  let listed: Awaited<ReturnType<EngineInterface['agent']['list']>> = []
  try {
    listed = await $.agent.list()
  } catch {
    return
  }
  const status: Record<string, string> = {}
  for (const a of listed) status[a.id] = a.status
  const t = await $.clock.now()
  const map: Record<string, AgentState> = { completed: 'done', failed: 'failed', killed: 'stopped', idle: 'idle', running: 'running' }
  await update($, nodes, list => {
    let changed = false
    const next = list.map(n => {
      const s = map[status[n.id] ?? '']
      if (!isLive(n) || s === undefined || s === n.state) return n
      changed = true
      return applyState(n, s, t)
    })
    // Adopt agents that were spawned before this mod loaded (no agent.spawn seen).
    const known = new Set(list.map(n => n.id))
    for (const a of listed) {
      if (known.has(a.id)) continue
      const s = map[a.status]
      if (s !== 'running' && s !== 'idle') continue
      const info = a as unknown as Record<string, unknown>
      const text = (k: string) => (typeof info[k] === 'string' ? (info[k] as string) : undefined)
      changed = true
      next.push({
        id: a.id,
        toolUseId: '',
        parent: text('parentAgentId'),
        batch: 'earlier',
        desc: text('description') ?? text('name') ?? 'started before the pane loaded',
        type: text('subagentType') ?? text('type') ?? 'agent',
        model: text('model'),
        isBackground: true,
        isFork: false,
        isTeammate: false,
        isWorkflow: false,
        state: s,
        spawnedAt: t,
        runStart: t,
        busyMs: 0,
      })
    }
    return changed ? next : list
  })
}

async function tick($: EngineInterface) {
  ticks += 1
  const t = await $.clock.now()
  await update($, now, () => t)
  const list = await read($, nodes)
  const live = list.some(isLive)
  if (ticks % 3 === 0) await reconcile($)
  if (!live && !(await isPaneShown($))) stopTicker()
}

function stopTicker() {
  ticker?.cancel()
  ticker = undefined
}

async function startTicker($: EngineInterface) {
  if (ticker !== undefined) return
  ticker = $.clock.every(1000, () => void tick($))
}

const applyState = (n: AgentNode, s: AgentState, t: number): AgentNode => {
  const add = n.state === 'running' ? Math.max(0, t - n.runStart) : 0
  if (s === 'running') return { ...n, state: s, runStart: t, endedAt: undefined }
  if (s === 'idle') return { ...n, state: s, busyMs: n.busyMs + add, runStart: t }
  return { ...n, state: s, busyMs: n.busyMs + add, endedAt: t }
}

async function recordSpawn($: EngineInterface, e: AgentSpawnInput, r: AgentSpawnResult) {
  const t = await $.clock.now()
  await update($, now, () => t)
  if (e.parentAgentId === undefined && e.parentModel) await update($, rootModel, () => e.parentModel)
  const agentId = r.deny === undefined ? r.agentId : undefined
  const resumed = e.resume?.agentId
  await update($, nodes, list => {
    if (resumed !== undefined && list.some(n => n.id === resumed)) {
      return list.map(n => (n.id === resumed ? applyState(n, r.deny === undefined ? 'running' : 'failed', t) : n))
    }
    const id = agentId ?? `${r.deny === undefined ? 'remote' : 'refused'}:${e.tool_use_id || t}`
    if (list.some(n => n.id === id)) return list
    const siblings = list.filter(n => n.parent === e.parentAgentId).sort((a, b) => a.spawnedAt - b.spawnedAt)
    const prev = siblings[siblings.length - 1]
    const batch = e.workflow
      ? `wf:${e.workflow.runId}`
      : prev !== undefined && t - prev.spawnedAt < BATCH_MS
        ? prev.batch
        : `${e.parentAgentId ?? 'main'}@${t}`
    const node: AgentNode = {
      id,
      toolUseId: e.tool_use_id,
      parent: e.parentAgentId,
      batch,
      desc: e.description || (e.fork ? 'fork' : e.subagentType),
      type: e.subagentType,
      model: r.deny === undefined ? r.model : e.model,
      isBackground: e.background,
      isFork: e.fork,
      isTeammate: e.isTeammate === true,
      isWorkflow: e.workflow !== undefined,
      state: r.deny === undefined ? 'running' : 'failed',
      spawnedAt: t,
      runStart: t,
      busyMs: 0,
      endedAt: r.deny === undefined ? undefined : t,
    }
    return [...list, node].slice(-200)
  })
  await startTicker($)
}

async function recordReport($: EngineInterface, agentId: string, status: 'completed' | 'failed' | 'stopped') {
  const t = await $.clock.now()
  const s: AgentState = status === 'completed' ? 'done' : status === 'failed' ? 'failed' : 'stopped'
  await update($, nodes, list => list.map(n => (n.id === agentId && isLive(n) ? applyState(n, s, t) : n)))
  await update($, now, () => t)
}

async function registerCommands($: EngineInterface) {
  for (const c of COMMANDS) {
    try {
      await $.command.register(c)
    } catch (err) {
      $.ui.toast(`agent-graph: /${c.name} skipped (${String(err).slice(0, 80)})`)
    }
  }
}

async function onStart($: EngineInterface) {
  await registerCommands($)
  await openPane($)
  await startTicker($)
}

async function toggle($: EngineInterface, args: string) {
  const want = args.trim().toLowerCase()
  const shown = await isPaneShown($)
  const show = want === 'show' ? true : want === 'hide' ? false : !shown
  await update($, isHidden, () => !show)
  if (show) {
    await openPane($)
    await startTicker($)
  } else {
    try {
      await $.ui.close({ id: PANE })
    } catch {
      // already gone
    }
  }
  return show ? 'Agents pane shown.' : 'Agents pane hidden (/agents-graph to bring it back).'
}

async function clearFinished($: EngineInterface) {
  const before = (await read($, nodes)).length
  await update($, nodes, list => {
    const keep = new Set(list.filter(isLive).map(n => n.id))
    // Keep a finished agent that still has a live descendant, so the tree holds.
    let grew = true
    while (grew) {
      grew = false
      for (const n of list) {
        if (n.parent !== undefined && keep.has(n.id) && !keep.has(n.parent) && list.some(p => p.id === n.parent)) {
          keep.add(n.parent)
          grew = true
        }
      }
    }
    return list.filter(n => keep.has(n.id))
  })
  const after = (await read($, nodes)).length
  return `Cleared ${before - after} finished agent${before - after === 1 ? '' : 's'}.`
}

async function onPaneClosed($: EngineInterface, id: string, kind: string) {
  if (id === PANE && kind === 'person') await update($, isHidden, () => true)
}

// ---------- hooks ----------
export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await onStart($)
    return next(e)
  })

  on('session.attach', async ($, e, next) => {
    await openPane($)
    await startTicker($)
    await reconcile($)
    return next(e)
  })

  on('agent.spawn', async ($, e, next) => {
    const r = await next(e)
    try {
      await recordSpawn($, e, r)
    } catch {
      // drawing is best effort; never block a spawn
    }
    return r
  })

  on('agent.report', async ($, e, next) => {
    const r = await next(e)
    try {
      await recordReport($, e.agentId, e.status)
    } catch {
      // best effort
    }
    return r
  })

  on('ui.close', async ($, e, next) => {
    const r = await next(e)
    await onPaneClosed($, e.id, e.origin.kind)
    return r
  })

  on('command.run', { command: 'agents-graph' }, async ($, e) => ({ text: await toggle($, e.args ?? ''), isTextDisplayOnly: true }))

  on('command.run', { command: 'agents-clear' }, async $ => ({ text: await clearFinished($), isTextDisplayOnly: true }))

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text } = $.ui.resolve(e)
    const list = await read($, nodes)
    const tNow = await read($, now)
    const model = await read($, rootModel)
    const t = Math.max(tNow, ...list.map(n => n.runStart))
    const frame = Math.floor(t / 1000)
    const W = Math.max(24, Math.min(64, e.props.bodyColumns || 40))
    const rows = e.props.scroll?.bodyRows
    const lines = e.props.placement === 'widget' ? glanceLines(list, t, frame, W) : buildLines(list, model, t, frame, W, rows)
    return (
      <Box flexDirection="column">
        {lines.map(l => (
          <Box flexDirection="row">
            {l.filter(s => s.t !== '').map(s => (
              <Text mono color={s.c} bold={s.b} dimColor={s.d}>
                {s.t.replace(/ /g, '\u00a0')}
              </Text>
            ))}
          </Box>
        ))}
      </Box>
    )
  })
}
