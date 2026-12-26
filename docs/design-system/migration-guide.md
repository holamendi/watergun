# Changing the interface

## Adding a component

Add one when the same thing appears a second time.

1. Put the helper in the module it belongs to, and its markup in `app/views/shared/ui/` when it is more than a tag or two.
2. Style it in `application.css` with tokens.
3. Show it at `/design-system` in every state, including disabled, error and long text.
4. Describe it in [components.md](components.md). A test fails while a public helper is missing there.
5. Test what it promises: labels, states, the attributes a screen reader needs.

## Checklist for a UI change

- [ ] Built from existing components, or adds one as above
- [ ] Looks right in light and dark, on a desktop and at 390px wide
- [ ] Works with the keyboard, and focus is visible
- [ ] Empty, loading, failed and very long content are handled
- [ ] `script/check-ui-consistency` passes
- [ ] `mise exec -- bin/rails test` passes

## Checking in a real browser

`test/system/settings_browser_test.py` drives the settings screens at three widths: control sizes, menus, dialogs, copy, saving and confirmations. It needs a test server with sample rows and a signed test session, never a production one.

```sh
python test/system/settings_browser_test.py \
  --state /scratch/browser-state.json --output /scratch/screenshots \
  --origin http://127.0.0.1:3138 --chromium /path/to/chrome \
  --service-settings-path '/projects/<project_id>/services/<service_id>/edit'
```

The state file holds `cookie` (the signed `session_token`) and `base` (the app's path). The app needs variables `UI_EXAMPLE` = `example-only` and `SECOND_EXAMPLE` = `second-example`, a domain and a storage mount. The service needs the connection string `postgresql://ui.example.test/example_database`. Keep the state file out of the repository and delete it afterwards.

After changing only CSS, rebuild the test assets with `RAILS_ENV=test bin/vite build --mode test --force`.
