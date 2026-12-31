window.__ModuleLoader__.load({
  id: 'dsh-android-web-example',
  factory: require => {
    const React = require('react')
    function Counter() {
      const [count, setCount] = React.useState(0)
      return React.createElement('section', {style: {padding: 16}},
        React.createElement('h3', null, 'DSH Web panel'),
        React.createElement('p', null, 'Rendered by the plugin in DSH Web.'),
        React.createElement('button', {
          type: 'button', onClick: () => setCount(n => n + 1),
          style: {color: 'inherit', border: '1px solid currentColor', borderRadius: 10, padding: '10px 22px'}
        }, 'Count: ' + count))
    }
    return {
      inject: ['slots'],
      apply(ctx) {
        ctx.slots.inject('plugins.bundle.config', () => ctx.slots.register(
          {name: 'plugins.bundle.config', key: 'dsh-android-web-example'}, Counter))
        ctx.slots.inject('plugins.tab', () => ctx.slots.register(
          {name: 'plugins.tab', id: 'android-counter', label: () => 'Counter'}, Counter))
        ctx.slots.inject('plugins.row.config', () => ctx.slots.register(
          {name: 'plugins.row.config', key: 'dsh-android-web-example#dsh-android-web-example'},
          ({view}) => view === 'summary' ? 'Try a local counter.' : React.createElement(Counter)))
      }
    }
  }
})
