# wtm.fish - Git Worktree Manager for Fish Shell

A powerful Git worktree manager for Fish shell that makes working with multiple branches effortless.
![Fish Shell](https://img.shields.io/badge/fish-v4.0+-blue.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)

## Features

- 🎯 **Interactive Selection** - Browse and switch between worktrees with fzf
- ⚡ **Quick Switch** - Jump back to the previous worktree with `wtm -`
- 🌳 **Smart Worktree Management** - Create, remove, and list worktrees with ease
- 🔄 **File Syncing** - Optionally sync staged/modified/untracked files when creating new worktrees
- 🧹 **Auto Cleanup & Prune** - Remove stale or merged worktrees and branches automatically
- 🪝 **Custom Hooks** - Run project-specific (`.wtm_hook.fish`) or global (`~/.config/wtm/hook.fish`) scripts after worktree creation
- 📝 **Rich Previews** - See worktree status, changes, and recent commits in fzf preview
- 🎨 **Beautiful UI** - Colorful and informative terminal interface

## Requirements

- Fish shell v4.0+
- Git v2.5+ (with worktree support)
- [fzf](https://github.com/junegunn/fzf) (for interactive selection)
- `lsof` or Linux `/proc` with `readlink` (for checking activity before pruning)

## Installation

### Using Fisher

```fish
fisher install ktym4a/wtm.fish
```

### Manual Installation

```fish
# Clone the repository
git clone https://github.com/ktym4a/wtm.fish.git ~/.config/fish/wtm.fish
# Source the functions
ln -s ~/.config/fish/wtm.fish/functions/wtm.fish ~/.config/fish/functions/
ln -s ~/.config/fish/wtm.fish/completions/wtm.fish ~/.config/fish/completions/
```

## Usage

### Interactive Mode

Simply run `wtm` without arguments to interactively select and switch between worktrees:

```fish
wtm
```

This opens an fzf interface showing:

- All available worktrees
- Current branch status
- Changed files
- Recent commits

### Create a New Worktree

Worktrees are stored in the `.git/wtm/` directory of your repository.

```fish
# Create from main branch (default)
wtm add feature/new-feature
# Create from specific base branch
wtm add hotfix/urgent-fix --base develop
# Create a worktree from an existing branch
wtm add existing-feature-branch
# Create and sync current changes
wtm add feature/continue-work --sync
```

### Open a Worktree

The `open` subcommand provides similar functionality to the interactive mode but allows specifying a branch directly. It's useful for scripting or when you know exactly which worktree you want to open.

```fish
# Open the worktree of the current feature/feature-1
wtm open feature/feature-1
```

### Switch to Previous Worktree

Quickly switch back to the previously visited worktree (like `cd -` or `git switch -`):

```fish
wtm -
```

Running `wtm -` repeatedly toggles back and forth between two worktrees. `wtm open -` is also supported.

### Remove a Worktree

```fish
# Interactive selection
wtm remove
# Remove the path of the specific branch
wtm remove feature/old-feature
# Remove specific branch and path
wtm remove -b feature/old-feature
```

### List All Worktrees

```fish
wtm list
```

### Clean Stale Worktrees

Removes worktrees that are older than a specified number of days and have no uncommitted changes.

```fish
# Remove worktrees older than 30 days (default)
wtm clean
# Remove worktrees older than 7 days
wtm clean --days 7
# Preview what would be removed
wtm clean --dry-run
```

### Prune Merged Worktrees

Remove worktrees and local branches merged into `main`, `master`, or a specified base branch. Preview the selection first, especially if you use detached worktrees.

```fish
# Remove worktrees and branches merged into main/master
wtm prune

# Preview what would be pruned without deleting
wtm prune --dry-run

# Remove worktrees merged into a specific branch
wtm prune --base develop

# Force removal even if worktree has uncommitted changes
wtm prune --force

# Alternatively via clean subcommand
wtm clean --merged
```

`wtm prune` checks Git history and patch equivalence first. If a merge cannot be confirmed locally, it queries the base branch's upstream (or `origin` by default) once per run, following all result pages. This can find squash merges even when your local base is out of date.

| Remote host | Optional tools |
| --- | --- |
| `github.com` or `github.*` | `gh` |
| `gitlab.com` or `gitlab.*` | `glab` and `jq` |
| `gitea.*` or a host listed by `gt auth status` | `gt` |

Authenticate the relevant CLI for your host. If the tools are missing or a query fails, pruning uses local Git results only. Use `wtm prune --dry-run --verbose` to see skipped worktrees and lookup failures.

The remote check requires a merged PR or MR targeting the selected branch whose source SHA matches the full worktree HEAD. A deleted source branch still matches. A closed but unmerged request or a request for an older commit does not qualify. Remote matches show the request number, for example `[REMOVE] Branch: feat/search (#42 merged into origin/main)`.

Pruning includes detached worktrees, even outside `.git/wtm/`. Only the worktree is removed for a detached HEAD. The current worktree, `main`, `master`, and the base branch are protected. Dirty worktrees are skipped unless you pass `--force`. Remote branches are never deleted.

`wtm prune` and `wtm clean --merged` keep a worktree and its local branch if a visible process has its working directory or an open file anywhere inside the worktree. They also skip locked worktrees and unfinished Git operations such as a rebase or bisect. These protections apply even with `--force`. If process inspection fails, pruning stops.

An agent may release all files and leave the directory between commands. To protect its worktree for the whole session, lock it explicitly and unlock it when the session ends.

```fish
git worktree lock --reason "Agent session" /path/to/worktree
git worktree unlock /path/to/worktree
```

### Operate Files Across Worktrees

You can `cp` (copy), `mv` (move), or `diff` files between the current worktree and another worktree. This is useful for sharing changes or comparing files without committing.

```fish
# Copy a file to the 'feature/new-ui' worktree
wtm cp -b feature/new-ui src/styles/main.css

# Move a file to the 'hotfix/bug-123' worktree
wtm mv -b hotfix/bug-123 docs/README.md

# Diff a file with the 'develop' worktree
wtm diff -b develop src/app.js
```

### Switch to Main Branch

```fish
wtm main
```

### Initialize Hook Template

Create a `.wtm_hook.fish` file in the current repository for project-specific hooks.

```fish
wtm init
```

### Run Hooks on Existing Worktrees

Run hooks on existing worktrees to re-execute setup tasks like copying environment files, creating symlinks, or running initialization commands.

```fish
# Interactive selection (opens fzf interface)
wtm hook

# Run hook on specific branch
wtm hook feature/new-ui

# Run hooks on all worktrees
wtm hook --all

# Run on all worktrees with verbose output
wtm hook --all --verbose
```

Hooks receive these environment variables:
- `WTM_WORKTREE_PATH` - Path to the worktree
- `WTM_BRANCH_NAME` - Name of the branch
- `WTM_BASE_BRANCH` - Current branch in the worktree
- `WTM_PROJECT_ROOT` - Path to the original project root
- `WTM_TIMESTAMP` - Current timestamp

## Command Reference

| Command | Description |
|---------|-------------|
| `wtm` | Interactive worktree selection with fzf |
| `wtm -` | Switch to the previously visited worktree |
| `wtm open [<branch>]` | Open existing worktree (interactive if no branch specified; accepts `-`) |
| `wtm add <branch>` | Create new worktree. If the branch doesn't exist locally, it checks for a remote branch and creates a tracking branch if found. Otherwise, it creates a new branch. |
| `wtm remove [<branch>]` | Remove worktree and branch |
| `wtm list` | List all worktrees |
| `wtm clean` | Clean up stale worktrees with no uncommitted changes |
| `wtm prune` | Clean up worktrees and branches merged into main/master |
| `wtm cp -b <branch> <files...>` | Copy files to another worktree |
| `wtm mv -b <branch> <files...>` | Move files to another worktree |
| `wtm diff -b <branch> <files...>` | Diff files with another worktree |
| `wtm init` | Create a project-specific hook template (`.wtm_hook.fish`) |
| `wtm main` | Switch to main/master branch |
| `wtm hook [<branch>]` | Run hooks on existing worktrees (interactive if no branch specified) |
### Global Options

- `-h, --help` - Show help message
- `-v, --verbose` - Enable verbose output
- `-q, --quiet` - Suppress informational output

### Add Options

- `-b, --base <branch>` - Base branch (default: main)
- `--sync` - Sync staged/modified/untracked files from current branch
- `--no-hook` - Skip hook execution (.wtm_hook.fish or global hook)

### Remove Options

- `-b, --branch` - Remove the branch as well
- `-f, --force` - Force removal of worktree with uncommitted changes or unmerged branches

### Clean Options

- `-n, --dry-run` - Show what would be removed
- `--days <n>` - Remove worktrees older than n days (default: 30)


### Prune Options

- `-b, --base <branch>` - Base branch to check merge against (default: main/master)
- `-n, --dry-run` - Show what would be removed
- `-f, --force` - Force removal of worktrees with uncommitted changes
### File Operation Options (`cp`, `mv`, `diff`)

- `-b, --branch <branch>` - The target worktree branch.

## Hook System

The hook system allows you to run custom commands after creating a new worktree. Hooks can also be run on existing worktrees using `wtm hook`. This is useful for:

- Copying environment files
- Installing dependencies
- Setting up symlinks
- Running initialization scripts

### Hook Priority

`wtm.fish` looks for a hook file in the following order, executing the first one it finds:

1. **Project-specific hook**: `.wtm_hook.fish` in the root of your Git repository.
2. **Global hook**: `~/.config/wtm/hook.fish`.
If a project-specific hook is found, the global hook is ignored.

### Example Hook File

After running `wtm init`, customize `.wtm_hook.fish` for project-specific tasks. For global tasks, create and edit `~/.config/wtm/hook.fish`.

```fish
#!/usr/bin/env fish
# Copy environment files
for env_file in .env .env.local
    if test -f "$WTM_PROJECT_ROOT/$env_file"
        cp "$WTM_PROJECT_ROOT/$env_file" "$WTM_WORKTREE_PATH/"
        echo "[COPY] $env_file"
    end
end
# Create symlink for node_modules
if test -d "$WTM_PROJECT_ROOT/node_modules"
    ln -s "$WTM_PROJECT_ROOT/node_modules" "$WTM_WORKTREE_PATH/node_modules"
    echo "[LINK] node_modules"
end
```

### Available Hook Variables

- `$WTM_WORKTREE_PATH` - Path to the new worktree
- `$WTM_BRANCH_NAME` - Name of the created branch
- `$WTM_BASE_BRANCH` - Base branch used for creation
- `$WTM_PROJECT_ROOT` - Path to the original project root
- `$WTM_TIMESTAMP` - Timestamp of worktree creation

## Workflow Examples

### Feature Development

```fish
# Start new feature
wtm add feature/user-authentication
# Work on the feature...
# Switch to another task
wtm add hotfix/login-bug
# Go back to feature
wtm  # Select interactively
# Clean up when done
wtm remove feature/user-authentication
```

### Parallel Development

```fish
# Create multiple feature branches
wtm add feature/ui-redesign
wtm add feature/api-v2
wtm add feature/documentation
# Switch between them instantly
wtm  # Use fzf to select
# See all active work
wtm list
# Clean up old branches
wtm clean --days 14
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
See `AGENTS.md` for repository guidelines and contributor expectations.

## License

MIT License - see [LICENSE](LICENSE) file for details.

## Author

ktym4a

## Acknowledgments

- Inspired by various worktree management tools
- Built with ❤️ for the Fish shell community
