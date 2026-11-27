import { expect, test } from 'claude-code/testing'

const PANE = {
  plugin: 'agent-graph',
  component: 'Pane',
  requestId: 'agent-graph',
  props: {
    title: 'Agents',
    isFocused: false,
    bodyColumns: 40,
    placement: 'dock',
    scroll: { offset: 0, bodyRows: 40 },
    view: {},
  },
} as const

const provider = { plugin: 'engine', tier: 'core' } as const
const base = { tool_use_id: 't', provider, parentModel: 'claude-opus-5-5', background: true, fork: false, prompt: 'go' }

test('a parallel batch fans out, one finishes, the pane shows both', async ($, on) => {
  let clock = 1_000_000
  let ids = 0
  on('command.register', (_, e) => ({ value: { command: e.name } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('ui.panes', () => ({ value: [] }))
  on('agent.list', () => ({ value: [] }))
  on('clock.now', () => ({ value: (clock += 200) }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('agent.spawn', () => ({ model: 'claude-sonnet-4-6', agentId: `a${++ids}` }))
  on('agent.report', (_, e) => ({ text: e.text }))

  await $.session.start({ cwd: '/', surface: 'desktop', isInteractive: true })
  await $.agent.spawn({ ...base, tool_use_id: 't1', description: 'Read the types', subagentType: 'Explore' })
  await $.agent.spawn({ ...base, tool_use_id: 't2', description: 'Scan the mods', subagentType: 'Explore' })
  await $.agent.report({ agentId: 'a1', subagentType: 'Explore', provider, status: 'completed', text: 'ok' })

  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...PANE, surface })
    expect((await ui.find({ type: 'Text', text: /AGENTS/ }))?.text).toBe('AGENTS ')
    expect((await ui.find({ type: 'Text', text: /2 in parallel/ }))?.text).toBe('2 in parallel')
    expect((await ui.find({ type: 'Text', text: /Read the types/ })) !== undefined).toBe(true)
    expect((await ui.find({ type: 'Text', text: /Scan the mods/ })) !== undefined).toBe(true)
    expect((await ui.find({ type: 'Text', text: /^✓$/ })) !== undefined).toBe(true)
    await ui.unmount()
  }
})

test('the empty pane still draws its idle art', async ($, on) => {
  on('command.register', (_, e) => ({ value: { command: e.name } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('ui.panes', () => ({ value: [] }))
  on('clock.now', () => ({ value: 5000 }))
  on('session.start', (_, e) => ({ cwd: e.cwd }))
  await $.session.start({ cwd: '/', surface: 'desktop', isInteractive: true })
  const ui = await $.ui.mount({ ...PANE, surface: 'desktop' })
  expect((await ui.find({ type: 'Text', text: /no agents yet/ })) !== undefined).toBe(true)
  await ui.unmount()
})
