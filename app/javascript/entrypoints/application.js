// To see this message, add the following to the `<head>` section in your
// views/layouts/application.html.erb
//
//    <%= vite_client_tag %>
//    <%= vite_javascript_tag 'application' %>
// console.log('Vite ⚡️ Rails')

// If using a TypeScript entrypoint file:
//     <%= vite_typescript_tag 'application' %>
//
// If you want to use .jsx or .tsx, add the extension:
//     <%= vite_javascript_tag 'application.jsx' %>

// console.log('Visit the guide for more information: ', 'https://vite-ruby.netlify.app/guide/rails')

// Example: Load Rails libraries in Vite.
//
import '@hotwired/turbo-rails'

// On the root element, because a live refresh redraws the body.
document.documentElement.classList.toggle('mac', /Mac|iPhone|iPad/.test(navigator.platform))

Turbo.StreamActions.redirect = function () {
  const url = this.getAttribute('url') || '/'
  Turbo.visit(url)
}

Turbo.StreamActions.close_dialog = function () {
  const dialog = document.getElementById(this.getAttribute('target'))
  if (dialog) dialog.close()
}

// A live refresh redraws the page. Leave alone what a person is in the middle of.
document.addEventListener('turbo:before-morph-element', (event) => {
  if (event.target.matches('#toasts, dialog[open], [popover]:popover-open')) event.preventDefault()
})
//
// import ActiveStorage from '@rails/activestorage'
// ActiveStorage.start()
//
// // Import all channels.
const channels = import.meta.glob('./**/*_channel.js')

// Example: Import a stylesheet in app/frontend/index.css
// import '~/index.css'
import { Application } from '@hotwired/stimulus'
import Notification from '@stimulus-components/notification'
import Dropdown from '@stimulus-components/dropdown'
import { registerControllers } from 'stimulus-vite-helpers'

const application = Application.start()

application.debug = process.env.NODE_ENV !== 'production'
window.Stimulus   = application

application.register('notification', Notification)
application.register('dropdown', Dropdown)
const controllers = import.meta.glob('~/controllers/*_controller.js', { eager: true })
registerControllers(application, controllers)


import Chartkick from "chartkick"
import { Chart } from "chart.js"
import "chartkick/chart.js"

// Charts take their colours from the same tokens as everything else.
const darkMode = window.matchMedia('(prefers-color-scheme: dark)')
const themeCharts = () => {
  const token = (name) => getComputedStyle(document.documentElement).getPropertyValue(`--color-${name}`).trim()
  Chart.defaults.color = token('text-secondary')
  Chart.defaults.borderColor = token('border')
  Chart.defaults.font.family = 'Inter, system-ui, sans-serif'
  Chartkick.options = { colors: [token('accent'), token('success'), token('warning'), token('error'), token('text-secondary')], points: false }
}
themeCharts()
darkMode.addEventListener('change', () => {
  themeCharts()
  Chartkick.eachChart((chart) => chart.redraw())
})
