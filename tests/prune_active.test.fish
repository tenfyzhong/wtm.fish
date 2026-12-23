# Exercise process detection with real worktrees and long-lived processes.
source (status dirname)/../functions/wtm.fish

set -l original $PWD
set -l repo (mktemp -d)
git init -q -b main "$repo"
cd "$repo"
git config core.hooksPath /dev/null
git config user.name Test
git config user.email test@example.com
echo tracked >file
git add file
git commit -qm initial

set -l root "$repo/.git/wtm"
git worktree add -qb busy "$root/agent [1]" main
git worktree add -qb idle "$root/agent" main
git worktree add -qb reserved "$root/reserved" main
git worktree lock --reason "Agent session" "$root/reserved"
git worktree add -q --detach "$root/detached" main

mkdir "$root/agent [1]/subdir"
cd "$root/agent [1]/subdir"
sleep 120 &
set -l agent $last_pid
cd "$repo"
sleep 120 <"$root/detached/file" &
set -l reader $last_pid

@test "prune previews only the idle sibling, even with --force" (
    set -l output (wtm prune --dry-run --force --verbose)
    contains -- "Would remove 1 worktrees" $output
    and string match -q '[REMOVE] Branch: idle *' -- $output
    and string match -q '*Active worktree: Branch: busy*' -- $output
    and string match -q '*Active worktree: Detached HEAD:*' -- $output
    and string match -q '*Locked worktree: Branch: reserved*' -- $output
    echo $status
) = 0

@test "clean --merged --force keeps active and locked worktrees and branches" (
    wtm clean --merged --force -q
    and test -d "$root/agent [1]" -a -f "$root/detached/file" -a -d "$root/reserved"
    and git show-ref --verify --quiet refs/heads/busy
    and git show-ref --verify --quiet refs/heads/reserved
    and test ! -d "$root/agent"
    and not git show-ref --verify --quiet refs/heads/idle
    echo $status
) = 0

kill $agent $reader
wait $agent $reader
git worktree unlock "$root/reserved"
@test "prune reconsiders worktrees when processes exit and locks are released" (
    set -l output (wtm prune)
    contains -- "Removed 3 worktrees" $output
    and test ! -d "$root/agent [1]" -a ! -d "$root/detached" -a ! -d "$root/reserved"
    and not git show-ref --verify --quiet refs/heads/busy
    echo $status
) = 0

git worktree add -qb debugging "$root/debugging" main
git -C "$root/debugging" bisect start >/dev/null
@test "prune keeps a clean worktree between git bisect steps" (
    wtm prune --force -q
    and test -d "$root/debugging"
    and git show-ref --verify --quiet refs/heads/debugging
    echo $status
) = 0

git worktree add -qb unchecked "$root/unchecked" main
function __wtm_process_paths
    return 1
end
@test "prune aborts safely when process inspection fails" (
    wtm prune --force -q 2>/dev/null
    test $status -ne 0
    and test -d "$root/unchecked"
    and git show-ref --verify --quiet refs/heads/unchecked
    echo $status
) = 0

cd "$original"
test -n "$repo"; and rm -r "$repo"
