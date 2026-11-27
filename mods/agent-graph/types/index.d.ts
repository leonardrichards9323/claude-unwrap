export type AgentState = 'running' | 'idle' | 'done' | 'failed' | 'stopped'

export type AgentNode = {
  id: string
  toolUseId: string
  parent?: string
  batch: string
  desc: string
  type: string
  model?: string
  isBackground: boolean
  isFork: boolean
  isTeammate: boolean
  isWorkflow: boolean
  state: AgentState
  spawnedAt: number
  runStart: number
  busyMs: number
  endedAt?: number
}

declare module 'claude-code' {
  interface PluginState {
    'agent-graph': {
      nodes: Shaped<AgentNode[]>
      now: number
      isHidden: boolean
      rootModel: string
    }
  }
}
