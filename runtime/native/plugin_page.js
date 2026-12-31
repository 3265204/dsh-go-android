// Installed inside DSH's plugin manager, which owns these slots. Only names
// and navigation cross this boundary. The client context stays in this closure.
function androidPluginPage(ctx, instance, config, tabs, React, Manager) {
  const listeners = new Set()
  let bundle = null
  const snapshot = () => bundle
  function subscribe(listener) {
    listeners.add(listener)
    return () => listeners.delete(listener)
  }

  const labels = entries => entries.map(({ id, label }) => ({ id, label }))
  const api = Object.freeze({
    inventory() {
      if (!ctx.get('pluginNavigation')) return null
      const { bundles, items, rows } = config.getSnapshot()
      return { configs: [...bundles], tabs: labels(tabs.getSnapshot()), items: labels(items), rows: [...rows] }
    },
    open({ name, tab, item, row, inline = false }) {
      const navigation = ctx.get('pluginNavigation')
      if (!navigation || [name, tab, item].filter(Boolean).length > 1) return false
      const ledger = config.getSnapshot()
      if (item && !ledger.items.some(entry => entry.id === item)) return false
      if (tab && !tabs.getSnapshot().some(entry => entry.id === tab)) return false
      if (row && (!name || !ledger.rows.has(name + '#' + row))) return false
      if (inline && name && !row && !ledger.bundles.has(name)) return false
      const next = inline && name && !row ? name : null
      if (bundle !== next) {
        bundle = next
        for (const listener of listeners) listener()
      }
      if (item) navigation.openItem(item)
      else if (name) {
        navigation.openBundle(name)
        if (row) instance.actions.setView({ kind: 'row', name, rowId: row })
      }
      else {
        navigation.openList()
        if (tab) instance.actions.setTab(tab)
      }
      return true
    },
  })
  ctx.effect(() => {
    window.__dshAndroidPlugins = api
    // Settings sections register after the Host describes its namespaces.
    // Signal a re-read, without sending any form data or accepting commands.
    const changed = () => window.DshPluginCatalog?.postMessage('changed')
    const offs = window.DshPluginCatalog ? [config.subscribe(changed), tabs.subscribe(changed)] : []
    return () => {
      for (const off of offs) off()
      if (window.__dshAndroidPlugins === api) delete window.__dshAndroidPlugins
      listeners.clear()
    }
  }, 'Android plugin navigation')

  return function AndroidPlugins(props) {
    const name = React.useSyncExternalStore(subscribe, snapshot)
    const content = React.useRef(null)
    React.useLayoutEffect(() => {
      if (!name || !content.current || !window.DshPluginCatalog || typeof ResizeObserver !== 'function') return
      // DSH mounts dialogs (including its first-run notice) directly under body.
      // They scroll independently and never change the measured form height.
      const selector = '[role="dialog"][aria-modal="true"], [role="alertdialog"][aria-modal="true"], dialog[open]'
      let height, last
      const report = () => {
        if (height === undefined) return
        const modal = document.querySelector(selector) !== null
        const message = JSON.stringify({ name, height, modal })
        if (message === last) return
        last = message
        window.DshPluginCatalog.postMessage(message)
      }
      const dialogs = new MutationObserver(report)
      dialogs.observe(document.body, { childList: true })
      const observer = new ResizeObserver(([entry]) => {
        height = Math.max(1, Math.ceil(entry.contentRect.height))
        report()
      })
      observer.observe(content.current)
      return () => {
        dialogs.disconnect()
        observer.disconnect()
      }
    }, [name])
    if (!name) return React.createElement(Manager, props)
    return React.createElement('div', {
      key: name, 'data-android-plugin': name,
      style: { width: '100%', height: '100%', overflow: 'auto', boxSizing: 'border-box' },
    }, React.createElement('div', { ref: content, style: { display: 'flow-root' } },
      props.renderSlot('plugins.bundle.config', { view: 'page' }, { entryKey: name })))
  }
}
