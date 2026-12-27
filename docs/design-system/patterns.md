# Patterns

How the screens are organised, and how the components make them.

## What each screen is for

| Screen | The question it answers |
|---|---|
| Projects (home) | Is everything all right, and if not, why? Every project is open: its apps, its services, and the cause of any failure. |
| Project | How does it hang together, and what changed? A map from addresses to apps to services, then the news. |
| App | What is live, what does it take, and what can I go back to? |
| Deploy | What happened? The log is the page, split into steps, open at the line that explains a failure. |
| Service | Who uses it, and how do I connect to it? |
| Activity | What happened, by day? |

Projects are the spine. The sidebar lists them and opens the current one to its apps and services. The server is context, so it sits at the bottom of the sidebar. Everything is added from a project, on one page.

## Page

```erb
<%= page_header(title: "Add to Storefront", breadcrumbs: [["Storefront", path]]) %>
<div class="page-body">
  …
</div>
```

App screens start with `projects/apps/masthead`, service screens with `projects/services/masthead`. They hold the header, the tabs and the live updates.

## List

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

## Health

`App#health` answers whether an app is `:running`, `:deploying`, `:failed` or `:not_deployed`. A failed deploy leaves the last version running, so `status` alone would call it active. Show health in lists, and keep `status` for logic.

Load lists of apps through `Project.for_navigation` or `App.preload_latest_deployments`. Otherwise each row runs its own query. `Container::Load` gives what an app or service uses now and by the hour.

## Failure

Say why where the failure is shown. `Deployment#failure_cause` finds the line of the log; `projects/apps/cause` shows it under a row, and `notice` shows it on a page of its own.

## Deploy log

`Deployment::Log` turns the output of a deploy into steps: Docker's own steps by their number, and Dokku's by their arrow. While a deploy runs, `Operations::Apps::Deploy` adds new steps and lines to the page, and a refresh at the end draws the final state.

## Settings

- App settings show one section at a time, inside `projects/apps/settings/layout`.
- Each form saves on its own. There is no page-wide save.
- Lists that can grow, such as variables and domains, have one "Add" button that opens a dialog.
- `danger_zone` comes last.

## Dialog

Use a dialog for a form with a few fields that adds one thing, and a page for anything longer.

- Content known up front: `modal` and `modal_trigger`.
- Content from the server: `modal` with `frame:`, and a page that renders `modal_frame`. A link with `data-turbo-frame` opens it. The page must also work when opened directly.

## Live updates

- One element changed: broadcast a replace of its partial. Keep its `id` inside the partial, or the next update has nothing to replace.
- A list whose order can change: broadcast a refresh and let the page morph, as home, projects, apps and activity do.

A morph keeps open dialogs, open menus and toasts.

## Deleting

A red-text button in `danger_zone`, or `menu_item` with `danger: true`. Always `turbo_confirm`, naming the thing: "Delete shop? This cannot be undone."

## Words

- Buttons say what happens: "Create app", not "Submit".
- The same action keeps its name in the button, the dialog title and the toast.
- An error says what is wrong and how to fix it.
- Deploy is the word for a deployment in the interface.
