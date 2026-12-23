# Completions for wtm - Git worktree manager

# Disable file completions for wtm
complete -c wtm -f

# Global options
complete -c wtm -s h -l help -d "Show help message"
complete -c wtm -s v -l verbose -d "Enable verbose output"
complete -c wtm -s q -l quiet -d "Suppress informational output"

# Subcommands
complete -c wtm -n __fish_use_subcommand -a add -d "Create new branch and worktree"
complete -c wtm -n __fish_use_subcommand -a remove -d "Remove worktree and branch"
complete -c wtm -n __fish_use_subcommand -a rm -d "Remove worktree and branch"
complete -c wtm -n __fish_use_subcommand -a list -d "List all worktrees"
complete -c wtm -n __fish_use_subcommand -a ls -d "List all worktrees"
complete -c wtm -n __fish_use_subcommand -a clean -d "Clean up stale worktrees"
complete -c wtm -n __fish_use_subcommand -a prune -d "Remove worktrees and branches merged into main/master"
complete -c wtm -n __fish_use_subcommand -a "-" -d "Switch to previous worktree"
complete -c wtm -n __fish_use_subcommand -a cp -d "Copy files to another worktree"
complete -c wtm -n __fish_use_subcommand -a diff -d "Diff files with another worktree"
complete -c wtm -n __fish_use_subcommand -a mv -d "Move files to another worktree"
complete -c wtm -n __fish_use_subcommand -a init -d "Create .wt_hook.fish template"
complete -c wtm -n __fish_use_subcommand -a main -d "Switch to default branch (main/master)"
complete -c wtm -n __fish_use_subcommand -a open -d "Open existing worktree"
complete -c wtm -n __fish_use_subcommand -a hook -d "Run hooks on existing worktrees"
complete -c wtm -n __fish_use_subcommand -a help -d "Show help message"

complete -c wtm -n "__fish_seen_subcommand_from open" -xa "(__wtm_git_worktree_branches --exclude-current)"
complete -c wtm -n "__fish_seen_subcommand_from open" -xa "-" -d "Previous worktree"
complete -c wtm -n "__fish_seen_subcommand_from open" -s h -l help -d "Show help for open command"

# Options for 'add' subcommand
complete -c wtm -n "__fish_seen_subcommand_from add" -s b -l base -xa "(git branch --format='%(refname:short)')" -d "Base branch (default: main)"
complete -c wtm -n "__fish_seen_subcommand_from add" -l sync -d "Sync staged/modified/untracked files"
complete -c wtm -n "__fish_seen_subcommand_from add" -l no-hook -d "Skip hook execution"
complete -c wtm -n "__fish_seen_subcommand_from add" -s h -l help -d "Show help for add command"
complete -c wtm -n "__fish_seen_subcommand_from add" -xa "(git branch --format='%(refname:short)')" -d "The branch to create worktree for"

# Options for 'remove' subcommand
# Complete with branch names from worktrees (excluding main/master and current branch)
complete -c wtm -n "__fish_seen_subcommand_from remove rm" -xa "(__wtm_git_worktree_branches --exclude-current --exclude-main)"
complete -c wtm -n "__fish_seen_subcommand_from remove rm" -s h -l help -d "Show help for remove command"
complete -c wtm -n "__fish_seen_subcommand_from remove rm" -s b -l branch -d "Remove the branch as well"
complete -c wtm -n "__fish_seen_subcommand_from remove rm" -s f -l force -d "Force removal of worktree or branch"

# Options for 'list' subcommand
complete -c wtm -n "__fish_seen_subcommand_from list ls" -s h -l help -d "Show help for list command"

# Options for 'clean' subcommand
complete -c wtm -n "__fish_seen_subcommand_from clean" -s n -l dry-run -d "Show what would be removed"
complete -c wtm -n "__fish_seen_subcommand_from clean" -l days -x -d "Remove worktrees older than n days"
complete -c wtm -n "__fish_seen_subcommand_from clean" -l merged -d "Remove worktrees merged into main/master"
complete -c wtm -n "__fish_seen_subcommand_from clean" -s f -l force -d "Allow dirty worktrees with --merged, still skip active and locked ones"
complete -c wtm -n "__fish_seen_subcommand_from clean" -s b -l base -xa "(git branch --format='%(refname:short)')" -d "Base branch (default: main)"
complete -c wtm -n "__fish_seen_subcommand_from clean" -s h -l help -d "Show help for clean command"

# Options for 'prune' subcommand
complete -c wtm -n "__fish_seen_subcommand_from prune" -s n -l dry-run -d "Show what would be removed"
complete -c wtm -n "__fish_seen_subcommand_from prune" -s f -l force -d "Allow dirty worktrees, still skip active and locked ones"
complete -c wtm -n "__fish_seen_subcommand_from prune" -s b -l base -xa "(git branch --format='%(refname:short)')" -d "Base branch (default: main)"
complete -c wtm -n "__fish_seen_subcommand_from prune" -s h -l help -d "Show help for prune command"
# Options for 'cp' subcommand
complete -c wtm -n "__fish_seen_subcommand_from cp" -s b -l branch -xa "(__wtm_git_worktree_branches --exclude-current)" -d "Target branch"
complete -c wtm -n "__fish_seen_subcommand_from cp" -s h -l help -d "Show help for cp command"
complete -c wtm -n "__fish_seen_subcommand_from cp" -F

# Options for 'diff' subcommand
complete -c wtm -n "__fish_seen_subcommand_from diff" -s b -l branch -xa "(__wtm_git_worktree_branches --exclude-current)" -d "Target branch"
complete -c wtm -n "__fish_seen_subcommand_from diff" -s h -l help -d "Show help for diff command"
complete -c wtm -n "__fish_seen_subcommand_from diff" -F

# Options for 'mv' subcommand
complete -c wtm -n "__fish_seen_subcommand_from mv" -s b -l branch -xa "(__wtm_git_worktree_branches --exclude-current)" -d "Target branch"
complete -c wtm -n "__fish_seen_subcommand_from mv" -s h -l help -d "Show help for mv command"
complete -c wtm -n "__fish_seen_subcommand_from mv" -F

# Options for 'hook' subcommand
complete -c wtm -n "__fish_seen_subcommand_from hook" -l all -d "Run hooks on all worktrees"
complete -c wtm -n "__fish_seen_subcommand_from hook" -s h -l help -d "Show help for hook command"
complete -c wtm -n "__fish_seen_subcommand_from hook" -xa "(__wtm_git_worktree_branches)" -d "Branch to run hook on"

# Helper function to get worktree branches (excluding main/master)
function __wtm_git_worktree_branches --description "Get worktree branches for completion"
    argparse -s exclude-current exclude-main -- $argv

    # Get current branch to exclude it
    set -l current_branch (git branch --show-current 2>/dev/null)

    # Get all worktree branches
    git worktree list 2>/dev/null | while read -l line
        set -l branch (echo $line | string match -r '\[([^\]]+)\]' | string split -f2 '[' | string trim -c ']')
        # Exclude main, master, and current branch
        if test -n "$branch"
            # and not string match -qr '^(main|master)$' "$branch"
            # and test "$branch" != "$current_branch"
            if set -ql _flag_exclude_current; and test "$branch" = "$current_branch"
                continue
            end
            if set -ql _flag_exclude_main; and string match -qr '^(main|master)$' "$branch"
                continue
            end
            echo $branch
        end
    end
end
