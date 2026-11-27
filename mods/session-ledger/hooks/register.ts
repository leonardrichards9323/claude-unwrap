import type { EngineInterface, Register } from 'claude-code'

import type { Ledger } from '../types'

const LEDGER = { plugin: 'session-ledger', key: 'ledger' } as const
const EMPTY: Ledger = { subjects: {}, done: [], written: [] }

/** Plain text on one line, regular hyphens only. */
export const clean = (s: string): string =>
  s.replace(/[‒-―−]/g, '-').replace(/\s+/g, ' ').trim()

export const dateOf = (ms: number): string => {
  const d = new Date(ms)
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}

const get = async ($: EngineInterface): Promise<Ledger> => {
  const { value } = await $.state.get(LEDGER)
  return value && typeof value === 'object' && Array.isArray(value.done) ? value : EMPTY
}

const markDone = async ($: EngineInterface, subject: string) => {
  const l = await get($)
  const s = clean(subject)
  if (s === '' || l.done.includes(s) || l.written.includes(s)) return
  await $.state.set(LEDGER, { ...l, done: [...l.done, s] })
}

const join = (...parts: string[]) => parts.join('/').replace(/[\\/]+/g, '/')

/** The nearest folder at or above `cwd` holding .git, or undefined. */
const repoRoot = async ($: EngineInterface, cwd: string): Promise<string | undefined> => {
  let dir = cwd.replace(/[\\/]+$/, '')
  for (let i = 0; i < 30 && dir !== ''; i++) {
    if (await $.fs.exists(join(dir, '.git'))) return dir
    const up = dir.replace(/[\\/][^\\/]*$/, '')
    if (up === dir) break
    dir = up
  }
  return undefined
}

const write = async ($: EngineInterface, homeRepo: string): Promise<string> => {
  const l = await get($)
  if (l.done.length === 0) return 'Session ledger: no completed tasks to log.'

  const cwd = await $.session.cwd()
  const root = (await repoRoot($, cwd)) ?? cwd
  const repoName = root.split(/[\\/]/).filter(Boolean).pop() ?? 'unknown'
  const ownWiki = await $.fs.exists(join(root, 'wiki'))

  let logPath: string
  let prefix = ''
  if (ownWiki) {
    logPath = join(root, 'wiki', 'log.md')
  } else if (homeRepo.trim() !== '') {
    logPath = join(homeRepo.trim(), 'wiki', 'log.md')
    prefix = `${repoName}: `
  } else {
    return 'Session ledger: this repo has no wiki/ and the home repo folder is not set; nothing written.'
  }

  const date = dateOf(await $.clock.now())
  const lines = l.done.map(s => `- ${date}: ${clean(prefix + s)}`)
  const existing = (await $.fs.exists(logPath)) ? String(await $.fs.read(logPath)) : '# Working log\n'
  const sep = existing.endsWith('\n') ? '' : '\n'
  await $.fs.write(logPath, `${existing}${sep}${lines.join('\n')}\n`)
  await $.state.set(LEDGER, { ...l, done: [], written: [...l.written, ...l.done] })
  return `Session ledger: wrote ${lines.length} line(s) to ${logPath}.`
}

export const register: Register = (on, options) => {
  const homeRepo = typeof options.homeRepo === 'string' ? options.homeRepo : ''

  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'ledger',
      description: 'Append completed tasks to wiki/log.md now',
    })
    return next(e)
  })

  on('command.run', { command: 'ledger' }, async $ => ({ text: await write($, homeRepo) }))

  on('tool.call', { tool: 'TaskCreate' }, async ($, e, next) => {
    const r = await next(e)
    try {
      const id = /#?(\d+)/.exec(r.text ?? '')?.[1]
      if (id !== undefined) {
        const l = await get($)
        await $.state.set(LEDGER, { ...l, subjects: { ...l.subjects, [id]: e.subject } })
      }
    } catch {}
    return r
  })

  on('tool.call', { tool: 'TaskUpdate' }, async ($, e, next) => {
    const r = await next(e)
    try {
      if (e.status === 'completed' && !r.isError && r.deny === undefined) {
        const subject = e.subject ?? (await get($)).subjects[e.taskId]
        if (subject) await markDone($, subject)
      }
    } catch {}
    return r
  })

  on('tool.call', { tool: 'TodoWrite' }, async ($, e, next) => {
    const r = await next(e)
    try {
      if (!r.isError && r.deny === undefined) {
        for (const t of e.todos) if (t.status === 'completed') await markDone($, t.content)
      }
    } catch {}
    return r
  })

  on('session.end', async ($, e, next) => {
    try {
      await write($, homeRepo)
    } catch {
      // A failed write must never block the session from ending.
    }
    return next(e)
  })
}
