import { expect, test } from 'claude-code/testing'

import { classify, keyOf } from '../hooks/register'

const BAND = {
  plugin: 'retro-band',
  component: 'AbovePrompt',
  props: { hasSurvey: false },
} as const

test('the rules sort prompts', async () => {
  expect(classify('No, use the other file')).toBe('yes')
  expect(classify("Don't use em dashes")).toBe('yes')
  expect(classify('I wish you had asked first')).toBe('yes')
  expect(classify('Build the ledger mod')).toBe('no')
  expect(classify('Can you try it again with the new data')).toBe('unsure')
  expect(keyOf("Don't use em dashes!")).toBe('don t use em dashes')
})

test('a correction shows the band, repeats count, Save asks for the fix', async ($, on) => {
  const submitted: string[] = []
  const store = new Map<string, unknown>()
  on('store.get', (_, e) => ({ value: store.get(e.key) }))
  on('store.set', (_, e) => {
    store.set(e.key, e.value)
    return { value: undefined }
  })
  on('prompt.submit', (_, e) => {
    submitted.push(e.text)
    return { text: e.text }
  })
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)
    return <Text>engine</Text>
  })

  const origin = { kind: 'composer' } as const
  await $.prompt.submit({ text: "Don't use em dashes", origin } as never)
  await $.prompt.submit({ text: "don't use em dashes.", origin } as never)

  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...BAND, surface })
    expect((await ui.find({ type: 'Text', text: /Turn this into a fix/ }))?.text).toContain('seen 2x')
    await ui.unmount()
  }

  const ui = await $.ui.mount({ ...BAND, surface: 'desktop' })
  await ui.press({ key: 'save' })
  expect(submitted.at(-1)).toContain('feedback-to-skill-loop')
  expect(submitted.at(-1)).toContain('made 2 times')
  expect((await ui.find({ type: 'Text', text: /engine/ }))?.text).toBe('engine')
  await ui.unmount()
})

test('an ordinary prompt shows nothing', async ($, on) => {
  on('prompt.submit', (_, e) => ({ text: e.text }))
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)
    return <Text>engine</Text>
  })
  await $.prompt.submit({ text: 'Build the ledger mod', origin: { kind: 'composer' } } as never)
  const ui = await $.ui.mount({ ...BAND, surface: 'terminal' })
  expect((await ui.find({ type: 'Text' }))?.text).toBe('engine')
  await ui.unmount()
})
