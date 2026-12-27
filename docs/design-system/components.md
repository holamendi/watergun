# Components

Every helper, with its signature. See them all at `/design-system` in development.

## Buttons and links

### `button`

```ruby
button(text = nil, href: nil, variant: :primary, size: :md, icon: nil, type: :button,
  class: nil, data: {}, method: nil, disabled: false, turbo_submits_with: nil, **options, &block)
```

- `href:` makes it a link; `method:` sends that link with another verb.
- Variants: `:primary` for the one main action of a page or form, `:secondary`, `:ghost` inside rows and headers, `:danger` for anything that deletes.
- Sizes: `:md` and `:sm`.

```erb
<%= button "Add to project", href: new_project_addition_path(project), icon: :plus %>
<%= button "Delete app", href: path, method: :delete, variant: :danger, data: {turbo_confirm: "Delete shop? This cannot be undone."} %>
```

### `submit_button`

```ruby
submit_button(text, variant: :primary, size: :md, **options)
```

Submits its form, and shows a spinner beside the text until the response arrives.

### `icon_button`

```ruby
icon_button(label:, icon: nil, variant: :ghost, class: nil, data: {}, aria: {}, **options, &block)
```

`label:` is required and is what a screen reader says. `icon:` takes a name from `IconHelper::ICON_PATHS`.

### `back_link`

```ruby
back_link(text, path, class: nil, data: {}, **options)
```

To the list a detail page belongs to: "All activity".

## Icons

### `icon`

```ruby
icon(name, size: 16, label: nil, class: nil)
```

Hidden from screen readers unless it has a `label:`. An unknown name raises. New icons are drawn on a 16-unit grid with a 1.4 stroke.

### `logo`

```ruby
logo(size: 30)
```

## Status

Every status in the app maps to one of four kinds: `ok`, `busy`, `failed` and `idle`. Add a new status to `StatusHelper::STATUS_KINDS`, not to a view.

### `status_icon`

```ruby
status_icon(status, size: 18, label: status.to_s.humanize)
```

The default way to show a state. Each kind has its own shape, so it reads without colour. Pass `label: nil` when the text beside it says the same.

### `status_badge`

```ruby
status_badge(status, label: status.to_s.titleize)
```

For a state that needs its word, such as a variable that is syncing. Leave it out when all is well.

### `status_kind`

Returns the kind for a status, for choosing between markup.

### `badge`

```ruby
badge(text, color: :neutral)
```

A label that is not one of the known statuses. Colours: `:neutral`, `:blue`, `:green`, `:yellow`, `:red`.

### `spinner`

```ruby
spinner(size: 16)
```

## Page structure

### `page_header`

```ruby
page_header(title:, subtitle: nil, breadcrumbs: nil, leading: nil, actions: nil, &block)
```

The only `h1` on the page. `breadcrumbs:` takes `[[text, path]]` for what the page belongs to, `subtitle:` is a line about it, `leading:` takes a status icon, and the block holds the actions.

### `section_header`

```ruby
section_header(title, count: nil, subtitle: nil, ruled: false, &block)
```

An `h2` over a list or form. `ruled: true` draws the line that opens a list of rows.

### `notice`

```ruby
notice(title:, status: :failed, meta: nil, body: nil, &block)
```

Something needs attention, or is under way. A failure gets a red ground. Say what happened, why, and what still works. Put the next step in the block.

### `empty_state`

```ruby
empty_state(title:, body: nil, icon: nil, actions: nil, &block)
```

Name what is missing and give the action that fills it.

### `danger_zone`

```ruby
danger_zone(title:, description:, actions: nil, &block)
```

The last section of a settings page. Say what is deleted, and confirm with `turbo_confirm`.

### `fact_list`

```ruby
fact_list("Commit" => sha, "Author" => author)
```

Labels with values. Pairs without a value are left out.

### `copy_field`

```ruby
copy_field(label:, value:)
```

A value to paste elsewhere. The result is announced, also when the browser refuses.

## Navigation

### `tab_nav`

```ruby
tab_nav([[text, path, current, {link_options}]], label:)
```

The tabs under a page header.

### `side_nav`

```ruby
side_nav([[text, path, current]], label:)
```

The sections of settings. It becomes a scrolling row on narrow panels.

### `nav_item`

```ruby
nav_item(text, path, icon: nil, current: false, trailing: nil)
```

A line in the sidebar. `icon:` takes a name or ready-made markup, such as a `status_icon`.

### `breadcrumbs`

```ruby
breadcrumbs([text, path], [text, path])
```

What a page belongs to, above its title. Usually passed through `page_header`.

### `tab_bar_item`

```ruby
tab_bar_item(text, path, icon:, current: false)
```

A tab at the bottom of the screen on phones.

### `navigation_projects`

The current server's projects with their apps and services, loaded once per request.

## Forms

### `form_field`

```ruby
form_field(form, attribute, label:, hint: nil, &block)
```

A label, a control, its hint and its errors. The block receives the attributes that connect them, so pass them on:

```erb
<%= form_field(form, :name, label: "App name") do |field| %>
  <%= form.text_field :name, class: "input", **field %>
<% end %>
```

Use `input` for text fields and selects, and add `input-mono` for values that are code. Error messages start with the label, so write validations as "does not exist".

### `check_field`

```ruby
check_field(form, attribute, label:, hint: nil)
```

## Dialogs and menus

### `modal`

```ruby
modal(id:, title:, frame: nil, &block)
```

A native `<dialog>`. With `frame:` it holds a Turbo frame, and opens when that frame loads.

### `modal_frame`

```ruby
modal_frame(frame_id, title:, &block)
```

What a `new` or `edit` page renders to fill that frame.

### `modal_trigger`

```ruby
modal_trigger(text = nil, modal_id:, data: {}, **options, &block)
```

A button that opens a dialog already on the page. It takes the options of `button`.

### `modal_footer`

```ruby
modal_footer(submit:, variant: :primary)
```

Cancel and submit, inside the form.

### `row_actions`

```ruby
row_actions(id:, label:, trigger: nil, &block)
```

The menu at the end of a row. It works with arrow keys, Home, End and Escape, and closes on scroll, on an outside click and before Turbo caches the page. Put it inside the element Turbo replaces, together with any dialog it opens.

### `menu_item`

```ruby
menu_item(text, href: nil, danger: false, **options)
```

## Numbers

### `meter`

```ruby
meter(label:, percent:, detail: nil)
```

A percentage with a thin bar, on one line. `detail:` is the amount behind it, shown on hover.

### `sparkline`

```ruby
sparkline(values, label:, max: 100, wide: false)
```

A trend beside a name. All rows share one scale, so a quiet app draws a flat line. `wide: true` fills the space it is in.

### `bytes_of`

`bytes_of(used, total)` gives "9.9 of 16 GB", or nothing when either is unknown.

### `short_time_ago`

`short_time_ago(time)` gives "3 h ago" in a `<time>` with the full date as its title.

### `short_duration`

`short_duration(seconds)` gives "1 min 48 s".

## Projects, deploys and activity

### `project_state`

`project_state(project)` says how a project is doing: "admin failed to deploy", "All running".

### `app_moment`

`app_moment(app)` gives when its newest version arrived, or what is happening to it.

### `deployment_outcome`

`deployment_outcome(deployment)` gives "Failed 3 h ago after 1 min 48 s".

### `deployment_commit`

`deployment_commit(deployment)` gives "9a38b74 by priya", linked to the commit.

### `log_offset`

`log_offset(time, started_at)` gives how far into a deploy a line was written, as "01:48".

### `operation_sentence`

`operation_sentence(operation)` tells what happened in one sentence: "Fix rounding went live on web-shop". Add a new operation's outcome to `OPERATION_OUTCOMES`.

### `operation_status`

`operation_status(operation)` gives the status to draw: an operation that is running is still under way, unlike a running app.

### `operation_target_name`

What an operation was about: the app, the host, the storage path.

### `operation_feed_path`

Where that sentence leads: a deploy opens its log, anything else its operation.

### `operations_by_day`

Groups operations under "Today", "Yesterday" and dates, for `operations/feed`.

## Shared partials

- `shared/_toast`: a short confirmation. Models and controllers send it; it leaves by itself.
- `shared/_pagination`: page links, shown when there is more than one page.
