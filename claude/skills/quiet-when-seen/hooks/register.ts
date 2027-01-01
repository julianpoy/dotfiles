import type { Register } from 'claude-code'

export const register: Register = on => {
  let wasSeen = false

  on('state.set', { plugin: 'engine', key: 'focus' }, ($, e, next) => {
    wasSeen = true
    return next(e)
  })

  on('classic.Stop', async ($, e, next) => {
    const focus = await $.state.get({ plugin: 'engine', key: 'focus' })
    wasSeen = focus.value === 'focused'
    return next(e)
  })

  on('classic.StopFailure', async ($, e, next) => {
    const focus = await $.state.get({ plugin: 'engine', key: 'focus' })
    wasSeen = focus.value === 'focused'
    return next(e)
  })

  on('classic.Notification', ($, e, next) =>
    e.notification_type === 'idle_prompt' && wasSeen ? {} : next(e),
  )
}
