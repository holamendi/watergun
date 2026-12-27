# Watergun design system

How Watergun's interface looks and how it is built. Read this before you change a screen.

- [components.md](components.md): every helper and what it is for
- [patterns.md](patterns.md): how screens are put together
- [migration-guide.md](migration-guide.md): adding a component, and the checklist for UI changes

**See it running:** `/design-system` shows every component in every state. It exists in development and test only. Open it in light and dark, and at phone width, when you change a component.

## Principles

1. **Quiet and precise.** Colour means status, or the one main action. Everything else is neutral.
2. **What is broken comes first.** A failure names its cause and offers the next step where it is shown.
3. **Rows and rules, not boxes.** Lists are separated by a line. A border around something means it stands apart.
4. **Say it once, plainly.** Sentence case, everyday words, no text that repeats what the screen already shows.
5. **Light and dark are equals.** Both follow the device. There is no switch.

## Where things live

| What | Where |
|---|---|
| Tokens and component classes | `app/assets/stylesheets/application.css` |
| Buttons, headers, forms, dialogs, menus | `app/helpers/ui_helper.rb` |
| Icons and the logo | `app/helpers/icon_helper.rb` |
| States of apps, services, deploys and activity | `app/helpers/status_helper.rb` |
| Words for projects, deploys and activity | `app/helpers/projects_helper.rb`, `deployments_helper.rb`, `operations_helper.rb` |
| Meters, trend lines, amounts and times | `app/helpers/metrics_helper.rb` |
| Sidebar, phone tabs, page tabs | `app/helpers/navigation_helper.rb` |
| Markup behind the helpers | `app/views/shared/ui/`, `app/views/shared/` |

Components are Rails helpers that render small partials. Turbo can broadcast them from a job, and they need no extra library.

## Tokens

Use the token, never a hex value or a Tailwind palette colour. The values are in `@theme`, with the dark ones right below it.

| Token | For |
|---|---|
| `base` | Behind the panel, logs, copied values |
| `surface` | The panel, dialogs, menus |
| `elevated` | Hover, selection, meter track |
| `border`, `border-strong` | Lines; edges of inputs and checkboxes |
| `text-primary`, `text-secondary` | Text; supporting text |
| `text-muted` | Decoration only, such as an icon in an empty state |
| `accent`, `accent-hover`, `on-accent` | The main action, links, focus, the open tab |
| `success`, `warning`, `error` and `-soft` | Status only |

Text tokens reach 4.5:1 on every background they are used on, and control edges reach 3:1. Check both modes when you change one.

Type is Inter, with JetBrains Mono for what a person could paste in a terminal: names of variables, hosts, commits, logs.

## Sizes

| | Desktop | Phone (under 640px) |
|---|---|---|
| Button, input | 36px | 44px |
| Small button | 30px | 44px |
| Icon button | 32px | 44px |

The sidebar gives way to a top bar and bottom tabs under 768px. Rows respond to the width of the panel, not the window.

## Layout utilities

Tailwind utilities are for arranging components: `flex`, `gap-*`, `max-w-*`. When the same group of utilities appears a second time, it is a component: give it a class or a helper.

Static `style=""`, inline `onclick`, and `<button>` without a `type` are rejected by `script/check-ui-consistency`.
