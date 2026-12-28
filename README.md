# T3 Code in DDEV Coder workspaces

Scripts for using [T3 Code](https://t3.codes) with Git worktrees in a
[DDEV Coder](https://docs.coder.ddev.com) workspace. In the freeform template,
each worktree gets its own running DDEV site. The `drupal-core` template supports
[only some of this](#templates).

| File | Purpose |
|---|---|
| `bin/ddev-worktree-up` | Sets up and starts a worktree's DDEV project |
| `bin/ddev-worktree-down` | Stops it, keeping the database |
| `bin/ddev-site-open` | Opens the site in the T3 thread's browser; `--external` only prints its Coder URL, to copy into your own browser |
| `bin/t3-default-actions` | Sets T3's default actions from `default-actions.json` |
| `bin/t3` | Runs the `t3` version that the T3 server last started with |
| `coder-startup.sh` | Runs at every workspace start: sets the default actions, starts T3 and installs its browser's libraries |

## Install

Do either of these in each workspace, with the same URL if you switch between
them:

- **In the Coder UI:** enter the URL of this repository in **Dotfiles URL**, when
  you create the workspace or later under **Settings → Parameters**. If the field
  is missing, update the workspace first. Every start then pulls updates. In a new
  workspace, `coder-startup.sh` first runs on the second start.
- **In a terminal:** run this once, and again to pull updates:

  ```bash
  coder dotfiles -y <URL of this repository>
  ```

Then restart the workspace, or run `~/.coder-startup.sh`. Without Coder, clone the
repository and run `./install.sh`; the clone has to stay where it is.

### From your own dotfiles repository

Add this repository as a submodule, using its HTTPS URL so that workspaces need
no SSH key to fetch it:

```bash
git submodule add <HTTPS URL of this repository> coder-t3-dotfiles
```

`coder dotfiles` doesn't fetch submodules, so do that in your own executable
`install.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
git submodule update --init
./coder-t3-dotfiles/install.sh
```

Your repository pins a commit of this one, so a change pushed here doesn't reach
your workspaces by itself. To roll it out, update the pin in your repository:

```bash
git submodule update --remote coder-t3-dotfiles
git commit -am "Update coder-t3-dotfiles" && git push
```

Then restart each workspace that has your repository as its **Dotfiles URL**. In
others, run `coder dotfiles -y <URL of your repository>` again.

## Actions

Every T3 project in the workspace gets these actions, unless it has its own:

| Name | Command | Runs |
|---|---|---|
| Open site | `ddev-site-open` | |
| Start site | `ddev-worktree-up` | on worktree creation |
| Show external link | `ddev-site-open --external` | |
| Stop site | `ddev-worktree-down` | when the thread settles |

They come from `default-actions.json`, which is written to T3's settings file.
Default actions that you change or remove in T3 are left alone after that. In a
project without DDEV, Start site and Stop site do nothing.

### Setup steps for a project

To install a site after `ddev start`, add `.ddev/worktree-setup.sh` to the
project. It runs in the worktree with Bash, each time Start site runs, so make
each step safe to repeat:

```bash
set -e
ddev composer install --no-interaction
```

Commit it, or keep it only in the main checkout, which its worktrees also use.

Or give the project its own actions in T3, which replace all the default ones.
Its Start site command can then take the steps as arguments, and set variables in
the web container with `--env`:

```bash
~/.local/bin/ddev-worktree-up --env 'DRUPAL_URI={url}' 'ddev composer install --no-interaction'
```

## Templates

| | `freeform` | `drupal-core` |
|---|---|---|
| T3 starts with the workspace | Yes | Yes |
| Libraries for T3's browser | Yes | Yes |
| A DDEV site per worktree | Yes | No |
| Open site, Show external link | Yes | Main checkout only |
| Start site, Stop site | Yes | No |

The `drupal-core` template runs one site, from the main checkout. Git ignores that
checkout's `.ddev` directory, so worktrees have no DDEV project. In a worktree,
Start site and Stop site do nothing, and the other two actions say there is no
site.

## External URLs

External URLs need a DDEV Coder image with
[ddev/coder-ddev#290](https://github.com/ddev/coder-ddev/pull/290). Without it,
worktrees only have their internal `*.ddev.site` URL.

## License

[MIT](LICENSE)
