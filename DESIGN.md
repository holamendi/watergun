# Watergun design

How Watergun's interface looks and how it is built. Read this before you change a screen.

`/design-system` shows every component in every state, in development and test only. Open it in light and dark, and at phone width, when you change a component.

## Principles

1. **Quiet and precise.** Colour means status, or the one main action. Everything else is neutral.
2. **What is broken comes first.** A failure names its cause and offers the next step where it is shown.
3. **Rows and rules, not boxes.** Lists are separated by a line. A border around something means it stands apart.
4. **Say it once, plainly.** Sentence case, everyday words, no text that repeats what the screen already shows.
5. **Light and dark are equals.** Both follow the device. There is no switch.

## Screens

| Screen | The question it answers |
|---|---|
| Projects (home) | Is everything all right, and if not, why? Every project is open: its apps, its services, and the cause of any failure. |
| Project | How does it hang together, and what changed? A map from addresses to apps to services, then the news. |
| App | What is live, what does it take, and what can I go back to? |
| Deploy | What happened? The log is the page, split into steps, open at the line that explains a failure. |
| Service | Who uses it, and how do I connect to it? |
| Activity | What happened, by day? |

Projects are the spine. The sidebar lists them and opens the current one to its apps and services. The server is context, so it sits at the bottom of the sidebar. Everything is added from a project, on one page.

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

## Components

Signatures are in the helpers. Pass the options shown here by name.

| Helper | Use |
|---|---|
| `button` | A button, or a link with `href:`. Variants: `:primary` for the one main action, `:secondary`, `:ghost` in rows and headers, `:danger` for deleting. Sizes: `:md`, `:sm`. |
| `submit_button` | Submits its form and shows a spinner until the response arrives. |
| `icon_button` | An icon alone. `label:` is required and is what a screen reader says. |
| `back_link` | To the list a detail page belongs to. |
| `icon`, `logo` | Icons are hidden from screen readers unless they have a `label:`. New ones use a 16-unit grid and a 1.4 stroke. |
| `status_icon` | The default way to show a state. Each kind has its own shape, so it reads without colour. `label: nil` when the text beside it says the same. |
| `status_badge` | A state that needs its word. Leave it out when all is well. |
| `status_kind` | `ok`, `busy`, `failed` or `idle` for a status. Add new statuses to `StatusHelper::STATUS_KINDS`, not to a view. |
| `badge`, `spinner` | A label that is not a status; something loading. |
| `page_header` | The only `h1`. Takes `breadcrumbs:`, `subtitle:`, `leading:`, and the actions in the block. |
| `section_header` | An `h2` over a list or form. `ruled: true` draws the line that opens a list. |
| `notice` | Something needs attention. Say what happened, why, and what still works, with the next step in the block. |
| `empty_state` | What is missing, and the action that fills it. |
| `danger_zone` | The last section of a settings page. |
| `fact_list` | Labels with values. Pairs without a value are left out. |
| `copy_field` | A value to paste elsewhere. |
| `tab_nav`, `side_nav` | Tabs under a page header; the sections of settings. |
| `nav_item`, `tab_bar_item` | A line in the sidebar; a tab at the bottom on phones. |
| `breadcrumbs` | What a page belongs to. Usually passed through `page_header`. |
| `navigation_projects` | The current server's projects with their apps and services, loaded once per request. |
| `form_field` | Label, control, hint and errors. The block receives attributes to pass on to the control. |
| `check_field` | A checkbox with its label and hint, all one target. |
| `modal`, `modal_trigger`, `modal_footer` | A native dialog, the button that opens it, and its cancel and submit. |
| `modal_frame` | What a `new` or `edit` page renders to fill a `modal` with `frame:`. |
| `row_actions`, `menu_item` | The menu at the end of a row. Put it inside the element Turbo replaces, together with any dialog it opens. |
| `meter`, `sparkline` | A percentage with a bar; a trend. All sparklines share one scale, so a quiet app draws a flat line. |
| `bytes_of`, `short_time_ago`, `short_duration` | "9.9 of 16 GB", "3 h ago", "1 min 48 s". |
| `project_state`, `app_moment` | How a project is doing; when an app's newest version arrived. |
| `deployment_outcome`, `deployment_commit`, `log_offset` | "Failed 3 h ago after 1 min 48 s", "9a38b74 by priya", "01:48". |
| `operation_sentence`, `operation_status`, `operation_target_name`, `operation_feed_path`, `operations_by_day` | An operation in the activity feed. Add a new operation's outcome to `OPERATION_OUTCOMES`. |

```erb
<%= form_field(form, :name, label: "App name") do |field| %>
  <%= form.text_field :name, class: "input", **field %>
<% end %>
```

Use `input` for text fields and selects, and add `input-mono` for values that are code. Error messages start with the label, so write validations as "does not exist".

## Patterns

### Page

```erb
<%= page_header(title: "Add to Storefront", breadcrumbs: [["Storefront", path]]) %>
<div class="page-body">
  …
</div>
```

App screens start with `projects/apps/masthead`, service screens with `projects/services/masthead`. They hold the header, the tabs and the live updates.

### List

Rows sit in a section with a ruled header. The whole row is one link when it leads somewhere.

```erb
<section>
  <%= section_header("Services", count: @services.size, ruled: true) %>
  <% @services.each do |service| %>
    <%= link_to path, class: "row" do %>
      <%= status_icon(service.status) %>
      <span class="row-main">
        <span class="row-title"><%= service.name %></span>
        <span class="row-detail"><%= service.type_name %></span>
      </span>
      <span class="row-time">…</span>
    <% end %>
  <% end %>
</section>
```

`row-figure` and `row-time` are fixed columns, so rows line up. The less important ones leave as the panel narrows. Use `row-compact` for a single line of text.

### Health

`App#health` answers whether an app is `:running`, `:deploying`, `:failed` or `:not_deployed`. A failed deploy leaves the last version running, so `status` alone would call it active. Show health in lists, and keep `status` for logic.

Load lists of apps through `Project.for_navigation` or `App.preload_latest_deployments`. Otherwise each row runs its own query. `Container::Load` gives what an app or service uses now and by the hour.

### Failure

Say why where the failure is shown. `Deployment#failure_cause` finds the line of the log; `projects/apps/cause` shows it under a row, and `notice` shows it on a page of its own.

### Deploy log

`Deployment::Log` turns the output of a deploy into steps: Docker's own steps by their number, and Dokku's by their arrow. While a deploy runs, `Operations::Apps::Deploy` adds new steps and lines to the page, and a refresh at the end draws the final state.

### Settings

- App settings show one section at a time, inside `projects/apps/settings/layout`.
- Each form saves on its own. There is no page-wide save.
- Lists that can grow, such as variables and domains, have one "Add" button that opens a dialog.
- `danger_zone` comes last.

### Dialog

Use a dialog for a form with a few fields that adds one thing, and a page for anything longer.

- Content known up front: `modal` and `modal_trigger`.
- Content from the server: `modal` with `frame:`, and a page that renders `modal_frame`. A link with `data-turbo-frame` opens it. The page must also work when opened directly.

### Live updates

- One element changed: broadcast a replace of its partial. Keep its `id` inside the partial, or the next update has nothing to replace.
- A list whose order can change: broadcast a refresh and let the page morph, as home, projects, apps and activity do.

A morph keeps open dialogs, open menus and toasts.

### Deleting

A red-text button in `danger_zone`, or `menu_item` with `danger: true`. Always `turbo_confirm`, naming the thing: "Delete shop? This cannot be undone."

### Words

- Buttons say what happens: "Create app", not "Submit".
- The same action keeps its name in the button, the dialog title and the toast.
- An error says what is wrong and how to fix it.
- Deploy is the word for a deployment in the interface.

## Changing the interface

### Layout utilities

Tailwind utilities are for arranging components: `flex`, `gap-*`, `max-w-*`. When the same group of utilities appears a second time, it is a component: give it a class or a helper.

Static `style=""`, inline `onclick`, and `<button>` without a `type` are rejected by `script/check-ui-consistency`.

### Adding a component

Add one when the same thing appears a second time.

1. Put the helper in the module it belongs to, and its markup in `app/views/shared/ui/` when it is more than a tag or two.
2. Style it in `application.css` with tokens.
3. Show it at `/design-system` in every state, including disabled, error and long text.
4. Describe it under Components above. A test fails while a public helper is missing there.
5. Test what it promises: labels, states, the attributes a screen reader needs.

### Checklist for a UI change

- [ ] Built from existing components, or adds one as above
- [ ] Looks right in light and dark, on a desktop and at 390px wide
- [ ] Works with the keyboard, and focus is visible
- [ ] Empty, loading, failed and very long content are handled
- [ ] `script/check-ui-consistency` passes
- [ ] `mise exec -- bin/rails test` passes

### Checking in a real browser

`test/system/settings_browser_test.py` drives the settings screens at three widths: control sizes, menus, dialogs, copy, saving and confirmations. It needs a test server with sample rows and a signed test session, never a production one.

```sh
python test/system/settings_browser_test.py \
  --state /scratch/browser-state.json --output /scratch/screenshots \
  --origin http://127.0.0.1:3138 --chromium /path/to/chrome \
  --service-settings-path '/projects/<project_id>/services/<service_id>/edit'
```

The state file holds `cookie` (the signed `session_token`) and `base` (the app's path). The app needs variables `UI_EXAMPLE` = `example-only` and `SECOND_EXAMPLE` = `second-example`, a domain and a storage mount. The service needs the connection string `postgresql://ui.example.test/example_database`. Keep the state file out of the repository and delete it afterwards.

After changing only CSS, rebuild the test assets with `RAILS_ENV=test bin/vite build --mode test --force`.
