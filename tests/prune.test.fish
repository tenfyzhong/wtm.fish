# Test suite for wtm prune and wtm clean --merged
source (status dirname)/../functions/wtm.fish

function setup_test_repo
    set -l tmp (mktemp -d)
    git init -b main $tmp >/dev/null 2>&1
    git -C $tmp config core.hooksPath ""
    git -C $tmp config user.name "Test User"
    git -C $tmp config user.email "test@example.com"
    echo "initial" > $tmp/file.txt
    git -C $tmp add file.txt
    git -C $tmp commit --no-verify -m "initial commit" >/dev/null 2>&1

    # Create merged branch and worktree
    git -C $tmp checkout -b feat-merged >/dev/null 2>&1
    echo "feature merged" >> $tmp/file.txt
    git -C $tmp commit --no-verify -am "feat merged commit" >/dev/null 2>&1
    git -C $tmp checkout main >/dev/null 2>&1
    git -C $tmp merge --no-verify feat-merged >/dev/null 2>&1
    mkdir -p $tmp/.git/wtm
    git -C $tmp worktree add $tmp/.git/wtm/feat-merged feat-merged >/dev/null 2>&1

    # Create squash-merged branch (e.g. PR merged as single commit) and worktree
    git -C $tmp checkout -b feat-squash >/dev/null 2>&1
    echo "feature squash 1" >> $tmp/squash.txt
    git -C $tmp add squash.txt
    git -C $tmp commit --no-verify -m "feat squash commit 1" >/dev/null 2>&1
    echo "feature squash 2" >> $tmp/squash.txt
    git -C $tmp commit --no-verify -am "feat squash commit 2" >/dev/null 2>&1
    git -C $tmp checkout main >/dev/null 2>&1
    git -C $tmp merge --squash feat-squash >/dev/null 2>&1
    git -C $tmp commit --no-verify -m "Squash feat-squash PR (#1)" >/dev/null 2>&1
    git -C $tmp worktree add $tmp/.git/wtm/feat-squash feat-squash >/dev/null 2>&1

    # Create rebase-merged branch and worktree
    git -C $tmp checkout -b feat-rebase >/dev/null 2>&1
    echo "feature rebase" >> $tmp/rebase.txt
    git -C $tmp add rebase.txt
    git -C $tmp commit --no-verify -m "feat rebase commit" >/dev/null 2>&1
    git -C $tmp checkout main >/dev/null 2>&1
    git -C $tmp cherry-pick feat-rebase >/dev/null 2>&1
    git -C $tmp worktree add $tmp/.git/wtm/feat-rebase feat-rebase >/dev/null 2>&1

    # Create unmerged branch and worktree
    git -C $tmp checkout -b feat-unmerged >/dev/null 2>&1
    echo "feature unmerged" >> $tmp/file.txt
    git -C $tmp commit --no-verify -am "feat unmerged commit" >/dev/null 2>&1
    git -C $tmp checkout main >/dev/null 2>&1
    git -C $tmp worktree add $tmp/.git/wtm/feat-unmerged feat-unmerged >/dev/null 2>&1

    echo $tmp
end
function cleanup_test_repo -a tmp
    test -n "$tmp" -a -d "$tmp"
    and rm -r $tmp
end

set -l repo (setup_test_repo)
set -l orig_pwd $PWD
cd $repo
@test "wtm prune: removes merged worktree and branch, keeps unmerged" (
    wtm prune -q
    set -l wt_merged_exists (test -d $repo/.git/wtm/feat-merged; and echo yes; or echo no)
    set -l branch_merged_exists (git branch --list feat-merged | string trim)
    set -l wt_squash_exists (test -d $repo/.git/wtm/feat-squash; and echo yes; or echo no)
    set -l branch_squash_exists (git branch --list feat-squash | string trim)
    set -l wt_rebase_exists (test -d $repo/.git/wtm/feat-rebase; and echo yes; or echo no)
    set -l branch_rebase_exists (git branch --list feat-rebase | string trim)
    set -l wt_unmerged_exists (test -d $repo/.git/wtm/feat-unmerged; and echo yes; or echo no)
    set -l branch_unmerged_exists (git branch --list feat-unmerged | string trim)

    test "$wt_merged_exists" = "no" -a -z "$branch_merged_exists" -a "$wt_squash_exists" = "no" -a -z "$branch_squash_exists" -a "$wt_rebase_exists" = "no" -a -z "$branch_rebase_exists" -a "$wt_unmerged_exists" = "yes" -a -n "$branch_unmerged_exists"
    echo $status
) = 0

cd $orig_pwd
cleanup_test_repo $repo

# Test dry run
set -l repo (setup_test_repo)
cd $repo
@test "wtm prune --dry-run: does not remove merged worktree or branch" (
    wtm prune --dry-run -q
    set -l wt_merged_exists (test -d $repo/.git/wtm/feat-merged; and echo yes; or echo no)
    set -l branch_merged_exists (git branch --list feat-merged | string trim)
    set -l wt_squash_exists (test -d $repo/.git/wtm/feat-squash; and echo yes; or echo no)
    set -l branch_squash_exists (git branch --list feat-squash | string trim)

    test "$wt_merged_exists" = "yes" -a -n "$branch_merged_exists" -a "$wt_squash_exists" = "yes" -a -n "$branch_squash_exists"
    echo $status
) = 0

cd $orig_pwd
cleanup_test_repo $repo

# Test clean --merged alias
set -l repo (setup_test_repo)
cd $repo
@test "wtm clean --merged: works as alias for prune" (
    wtm clean --merged -q
    set -l wt_merged_exists (test -d $repo/.git/wtm/feat-merged; and echo yes; or echo no)
    set -l branch_merged_exists (git branch --list feat-merged | string trim)

    test "$wt_merged_exists" = "no" -a -z "$branch_merged_exists"
    echo $status
) = 0

cd $orig_pwd
cleanup_test_repo $repo

# Test uncommitted changes protection and --force
set -l repo (setup_test_repo)
cd $repo
echo "dirty change" >> $repo/.git/wtm/feat-merged/file.txt
@test "wtm prune: skips merged worktree with uncommitted changes without force" (
    wtm prune -q
    set -l wt_merged_exists (test -d $repo/.git/wtm/feat-merged; and echo yes; or echo no)
    test "$wt_merged_exists" = "yes"
    echo $status
) = 0

@test "wtm prune --force: removes merged worktree with uncommitted changes" (
    wtm prune -f -q
    set -l wt_merged_exists (test -d $repo/.git/wtm/feat-merged; and echo yes; or echo no)
    test "$wt_merged_exists" = "no"
    echo $status
) = 0

cd $orig_pwd
cleanup_test_repo $repo

# Test remote squash-merged PR detection
function setup_remote_test_repo
    set -l origin (mktemp -d)
    git init -b main --bare $origin >/dev/null 2>&1

    set -l local (mktemp -d)
    git clone $origin $local >/dev/null 2>&1
    git -C $local config core.hooksPath ""
    git -C $local config user.name "Test User"
    git -C $local config user.email "test@example.com"
    echo "initial" > $local/file.txt
    git -C $local add file.txt
    git -C $local commit --no-verify -m "initial commit" >/dev/null 2>&1
    git -C $local push origin main >/dev/null 2>&1

    # Create feature branch in local
    git -C $local checkout -b feat-remote-squash >/dev/null 2>&1
    echo "remote squash work" > $local/squash.txt
    git -C $local add squash.txt
    git -C $local commit --no-verify -m "remote squash commit" >/dev/null 2>&1
    git -C $local checkout main >/dev/null 2>&1
    mkdir -p $local/.git/wtm
    git -C $local worktree add $local/.git/wtm/feat-remote-squash feat-remote-squash >/dev/null 2>&1
    # Simulate GitHub squash-merge on remote
    set -l remote_work (mktemp -d)
    git clone $origin $remote_work >/dev/null 2>&1
    git -C $remote_work config core.hooksPath ""
    git -C $remote_work config user.name "GitHub"
    git -C $remote_work config user.email "noreply@github.com"
    git -C $remote_work fetch $local feat-remote-squash:feat-remote-squash >/dev/null 2>&1
    git -C $remote_work merge --squash feat-remote-squash >/dev/null 2>&1
    git -C $remote_work commit --no-verify -m "Squash remote PR (#2)" >/dev/null 2>&1
    git -C $remote_work push origin main >/dev/null 2>&1
    rm -r $remote_work

    # Local fetches remote (origin/main is updated, but local main is not yet pulled)
    git -C $local fetch origin >/dev/null 2>&1
    git -C $local checkout main >/dev/null 2>&1

    echo "$local $origin"
end

set -l remotes (string split " " (setup_remote_test_repo))
set -l local_repo $remotes[1]
set -l origin_repo $remotes[2]
cd $local_repo
@test "wtm prune: detects and removes branch squash-merged into remote origin/main" (
    wtm prune -q
    set -l wt_remote_exists (test -d $local_repo/.git/wtm/feat-remote-squash; and echo yes; or echo no)
    set -l branch_remote_exists (git branch --list feat-remote-squash | string trim)

    test "$wt_remote_exists" = "no" -a -z "$branch_remote_exists"
    echo $status
) = 0

cd $orig_pwd
cleanup_test_repo $local_repo
cleanup_test_repo $origin_repo

# Test separator formatting in prune and preview output
set -l repo (setup_test_repo)
cd $repo
@test "wtm prune: outputs evaluated separator line instead of literal command" (
    set -l output (wtm prune)
    set -l literal_found (printf '%s\n' $output | string match -e '(string repeat' | wc -l | string trim)
    set -l separator_found (printf '%s\n' $output | string match -e (string repeat -n 50 '─') | wc -l | string trim)
    test "$literal_found" = "0" -a "$separator_found" -ge "1"
    echo $status
) = 0

@test "__wtm_preview_worktree: outputs evaluated separator line instead of literal command" (
    set -l wt_line "$repo [main]"
    set -l output (__wtm_preview_worktree $wt_line)
    set -l literal_found (printf '%s\n' $output | string match -e '(string repeat' | wc -l | string trim)
    set -l separator_found (printf '%s\n' $output | string match -e (string repeat -n 50 '─') | wc -l | string trim)
    test "$literal_found" = "0" -a "$separator_found" -ge "1"
    echo $status
) = 0

cd $orig_pwd
cleanup_test_repo $repo
