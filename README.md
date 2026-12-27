# T3 Code in DDEV Coder workspaces

Scripts for using [T3 Code](https://t3.codes) with Git worktrees in a
[DDEV Coder](https://docs.coder.ddev.com) freeform workspace. Each worktree gets
its own running DDEV site.

| File | Purpose |
|---|---|
| `bin/ddev-worktree-up` | Sets up and starts a worktree's DDEV project |
| `bin/ddev-worktree-down` | Stops it, keeping the database |
| `bin/ddev-site-open` | Opens the site in the T3 thread's browser; `--external` uses its Coder URL |
| `bin/t3` | Runs the `t3` version that the T3 server last started with |
| `coder-startup.sh` | Runs at every workspace start: starts T3 and installs its browser's libraries |

## Install

In each workspace, clone this repository into your home directory and run:

```bash
./install.sh
```

It links the scripts, so `git pull` updates them. Keep the clone where it is.

## Add the actions to a project

In T3 Code, open the project's settings and add these under **Actions**. T3
stores them per workspace, not in Git.

| Name | Command | Runs |
|---|---|---|
| Start site | `~/.local/bin/ddev-worktree-up` | on worktree creation |
| Open site | `~/.local/bin/ddev-site-open` | |
| Open external site | `~/.local/bin/ddev-site-open --external` | |
| Stop site | `~/.local/bin/ddev-worktree-down` | when the thread settles |

Anything specific to a project goes in its **Start site** command. Each argument
is a shell command that runs after `ddev start`, and `--env` sets a variable in
the web container. For example, for a Drupal site:

```bash
~/.local/bin/ddev-worktree-up --env 'DRUPAL_URI={url}' \
  'ddev composer install --no-interaction' \
  '[ -f web/sites/default/files/.installed ] || { ddev drush site:install -y && touch web/sites/default/files/.installed; }'
```

The action can be run again at any time, so make each step safe to repeat.

## External URLs

External URLs need a DDEV Coder image with
[ddev/coder-ddev#290](https://github.com/ddev/coder-ddev/pull/290). Without it,
worktrees only have their internal `*.ddev.site` URL.
