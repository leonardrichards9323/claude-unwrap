import { expect, test } from 'claude-code/testing'

import { clean, dateOf } from '../hooks/register'

const engine = (on: any, files: Map<string, string>, cwd: string) => {
  on('session.cwd', () => ({ value: cwd }))
  on('clock.now', () => ({ value: new Date(2026, 10, 22, 12).getTime() }))
  on('fs.exists', (_: unknown, e: any) => ({
    value: [...files.keys()].some(k => k === e.path || k.startsWith(`${e.path}/`)),
  }))
  on('fs.read', (_: unknown, e: any) => ({ value: files.get(e.path) ?? '' }))
  on('fs.write', (_: unknown, e: any) => {
    files.set(e.path, e.text)
    return { value: undefined }
  })
  on('command.register', () => ({ value: { command: 'ledger' } }))
  on('session.start', (_: unknown, e: any) => ({ cwd: e.cwd }))
  on('session.end', (_: unknown, e: any) => ({ sessionId: e.sessionId }))
  on('tool.call', (_: unknown, e: any) =>
    e.tool === 'TaskCreate'
      ? { result: {}, text: 'Task #3 created successfully: x' }
      : { result: {}, text: 'ok' },
  )
}

test('helpers keep lines plain and dated', async () => {
  expect(clean('Fix  the\u2014band')).toBe('Fix the-band')
  expect(dateOf(new Date(2026, 10, 2).getTime())).toBe('2026-11-02')
})

test('completed tasks land in the repo wiki once', async ($, on) => {
  const files = new Map([
    ['/r/app/.git', ''],
    ['/r/app/wiki/log.md', '# Working log\n'],
  ])
  engine(on, files, '/r/app/src')
  await $.session.start({ cwd: '/r/app/src', surface: 'terminal', isInteractive: true })
  await $.tool.call({ tool: 'TaskCreate', subject: 'Build retro band', description: 'd' } as never)
  await $.tool.call({ tool: 'TaskUpdate', taskId: '3', status: 'completed' } as never)
  await $.tool.call({ tool: 'TodoWrite', todos: [
    { content: 'Write tests', status: 'completed', activeForm: 'w' },
    { content: 'Later', status: 'pending', activeForm: 'l' },
  ] } as never)

  const r = await $.command.run({ command: 'ledger', args: '' } as never)
  expect(JSON.stringify(r)).toContain('wrote 2 line(s)')
  await $.session.end({ reason: 'prompt_input_exit', sessionId: 's' } as never)

  expect(files.get('/r/app/wiki/log.md')).toBe(
    '# Working log\n- 2026-11-22: Build retro band\n- 2026-11-22: Write tests\n',
  )
})

test('a repo without wiki/ goes to the home repo with its name', { options: { homeRepo: '/h/home-repo' } }, async ($, on) => {
  const files = new Map([
    ['/r/other/.git', ''],
    ['/h/home-repo/wiki/log.md', '# Working log\n'],
  ])
  engine(on, files, '/r/other')
  await $.tool.call({ tool: 'TodoWrite', todos: [{ content: 'Ship it', status: 'completed', activeForm: 's' }] } as never)
  await $.session.end({ reason: 'other', sessionId: 's' } as never)
  expect(files.get('/h/home-repo/wiki/log.md')).toBe('# Working log\n- 2026-11-22: other: Ship it\n')
})

test('no completed tasks writes nothing', async ($, on) => {
  const files = new Map([['/r/app/.git', ''], ['/r/app/wiki/log.md', 'x\n']])
  engine(on, files, '/r/app')
  await $.session.end({ reason: 'other', sessionId: 's' } as never)
  expect(files.get('/r/app/wiki/log.md')).toBe('x\n')
})
