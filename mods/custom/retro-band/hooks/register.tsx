import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { Correction } from '../types'

const pending = atom({ plugin: 'retro-band', key: 'pending' } as const, null)

const STORE_KEY = 'corrections'

// Plain rules first. STRONG means "this is a correction"; WEAK means "maybe".
const STRONG = [
  /^\s*(no|nope|wrong|stop)\b/i,
  /^\s*(don'?t|do not|never|always)\b/i,
  /\bI wish\b/i,
  /\b(that'?s|this is|you'?re) (wrong|not right|incorrect)\b/i,
  /\bnot what I (asked|wanted|meant)\b/i,
  /\bI (already )?told you\b/i,
  /\byou should(n'?t| not)? have\b/i,
]
const WEAK = [/\b(don'?t|do not|never|always|wrong|instead|actually|again)\b/i]

/** 'yes' | 'no' | 'unsure' from the rules alone. */
export const classify = (text: string): 'yes' | 'no' | 'unsure' => {
  if (STRONG.some(r => r.test(text))) return 'yes'
  if (WEAK.some(r => r.test(text))) return 'unsure'
  return 'no'
}

/** The words that identify a repeat: lower case, no punctuation, first 10 words. */
export const keyOf = (text: string): string =>
  text
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 10)
    .join(' ')

const loadAll = async ($: EngineInterface): Promise<Correction[]> => {
  const raw = await $.store.get(STORE_KEY)
  return Array.isArray(raw)
    ? raw.filter(
        (c): c is Correction =>
          typeof c?.key === 'string' && typeof c?.text === 'string' && typeof c?.count === 'number',
      )
    : []
}

const remember = async ($: EngineInterface, text: string): Promise<Correction> => {
  const all = await loadAll($)
  const key = keyOf(text)
  const short = text.trim().slice(0, 300)
  const found = all.find(c => c.key === key)
  const row: Correction = found
    ? { ...found, text: short, count: found.count + 1 }
    : { key, text: short, count: 1 }
  await $.store.set(STORE_KEY, [...all.filter(c => c.key !== key), row])
  return row
}

const modelSaysCorrection = async ($: EngineInterface, text: string): Promise<boolean> => {
  const r = await $.model.complete({
    model: 'haiku',
    effort: 'low',
    maxTokens: 5,
    timeoutMs: 10000,
    system: 'Answer with one word: yes or no.',
    prompt: `Is this message from a user correcting or redirecting an AI assistant's earlier work or behaviour?\n\n<message>${text.slice(0, 600)}</message>`,
  })
  return r.isAnswered && /^\s*yes/i.test(r.text)
}

const fixPrompt = (c: Correction) =>
  [
    'Run the feedback-to-skill-loop skill on this session for this correction from the owner' +
      (c.count > 1 ? ` (made ${c.count} times so far)` : '') +
      ':',
    '',
    `> ${c.text.replace(/\n/g, '\n> ')}`,
    '',
    'Mechanical mistakes become checks in standards/CHECKS.md. Judgement calls become skill rules or rules in standards/REVIEW_STANDARDS.md. Terms go to GLOSSARY.md. Never append to CLAUDE.md directly. Propose the changes before making them.',
  ].join('\n')

export const register: Register = on => {
  on('prompt.submit', async ($, e, next) => {
    const result = await next(e)
    const byPerson = e.origin?.kind === 'composer' || e.origin?.kind === 'bridge'
    if (e.command || e.isMeta || !byPerson) return result

    const verdict = classify(e.text)
    const isCorrection =
      verdict === 'yes' ||
      (verdict === 'unsure' && e.text.length <= 600 && (await modelSaysCorrection($, e.text)))
    if (isCorrection) {
      const row = await remember($, e.text)
      await update($, pending, () => row)
    }
    return result
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const c = await read($, pending)
    if (c === null || e.props.hasSurvey) return next(e)

    const { Box, Button, Text } = $.ui.resolve(e)
    const quote = c.text.length > 60 ? `${c.text.slice(0, 57)}...` : c.text

    return (
      <Box>
        <Text>
          Turn this into a fix?{c.count > 1 ? ` (seen ${c.count}x)` : ''}{' '}
        </Text>
        <Text dimColor>"{quote}" </Text>
        <Button
          key="save"
          label="Save"
          onPress={async () => {
            await update($, pending, () => null)
            void $.prompt.submit({ text: fixPrompt(c) })
          }}
        />
        <Button key="dismiss" label="Dismiss" onPress={() => update($, pending, () => null)} />
      </Box>
    )
  })
}
