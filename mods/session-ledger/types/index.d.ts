export type Ledger = {
  /** Task id to subject, from TaskCreate calls this session. */
  subjects: Record<string, string>
  /** Completed task subjects not yet written, in completion order. */
  done: string[]
  /** Subjects already written this session, so /ledger then exit writes nothing twice. */
  written: string[]
}

declare module 'claude-code' {
  interface PluginState {
    'session-ledger': { ledger: Ledger }
  }
}
