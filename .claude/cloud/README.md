# Watergun in a Claude Code cloud session

| File | Runs | Does |
| :- | :- | :- |
| `setup.sh` | Once, then cached with the environment | Installs mise, then Ruby and Node from `.tool-versions`, overmind, gems, npm packages, Docker images |
| `start.sh` | Every session, from the SessionStart hook in `.claude/settings.json` | Starts Docker, Postgres and local Dokku; prepares and seeds the databases |
| `runc-with-ca` | By Docker, for each container | Makes containers and image builds trust the cloud's HTTPS certificate |

`setup.sh` is pasted into the environment's **Setup script** box. After changing it here, paste it there again.
`start.sh` also runs `mise install`, `bundle install` and `npm ci` when something changed, so version bumps need no edit here.
It exits immediately outside a cloud session. Its log is `/tmp/watergun-start.log`; rerun it with
`CLAUDE_CODE_REMOTE=true .claude/cloud/start.sh`.

## Working here

- **App:** Postgres is already up, so run `OVERMIND_DAEMONIZE=1 overmind start -f Procfile.dev`, then open
  http://localhost:3000. Development signs you in automatically. Stop with `overmind quit`.
- **Tests, as in CI:** `bundle exec standardrb`, `script/check-ui-consistency`,
  `bin/vite build --clear --mode=test`, `bin/rails test`.
- **Browser checks:** Chrome is at `/usr/bin/google-chrome` (needs `--no-sandbox`).
- **Dokku:** `docker exec watergun-dokku dokku <command>`. Watergun reaches it as the server `local-dokku`
  (127.0.0.1:3022).
- **Deployed apps:** `curl -H "Host: <app>.dokku.local" http://127.0.0.1:8080/`. `bin/local-dokku dns` is macOS only.
  An app whose Dockerfile exposes another port is served on that port, inside the Dokku container only.

## Limits

- Creating or deploying an app *through Watergun's UI* needs a GitHub App installation in the development
  database, and a fresh session has none. Without one, use `dokku git:sync <app> <repo> <branch>` followed by
  `dokku ps:rebuild <app>`, which are the commands `Operations::Apps::Deploy` runs.
- GitHub webhooks and Let's Encrypt can't reach a cloud session.
- Databases, encryption keys and Dokku apps belong to one session and are throwaway.
