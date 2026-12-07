/** One correction the owner made, merged with its repeats. */
export type Correction = {
  /** Normalised words that identify repeats of the same correction. */
  key: string
  /** The most recent wording, cut to 300 characters. */
  text: string
  /** How many times this correction has been made, across sessions. */
  count: number
}

declare module 'claude-code' {
  interface PluginState {
    'retro-band': {
      /** The correction the band is offering to turn into a fix, or null. */
      pending: Correction | null
    }
  }
}
