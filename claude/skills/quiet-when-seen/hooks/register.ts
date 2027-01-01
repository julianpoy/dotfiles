import type { Register } from 'claude-code'

export const register: Register = on => {
  on('classic.Stop', async ($, e, next) => {
    const focus = await $.state.get({ plugin: 'engine', key: 'focus' })
    const isWaitingOnAgents = e.background_tasks?.some(
      task => task.type === 'subagent' || task.type === 'workflow',
    )
    return focus.value === 'focused' || isWaitingOnAgents ? {} : next(e)
  })

  on('classic.StopFailure', async ($, e, next) => {
    const focus = await $.state.get({ plugin: 'engine', key: 'focus' })
    return focus.value === 'focused' ? {} : next(e)
  })
}
