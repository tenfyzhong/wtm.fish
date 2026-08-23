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
    set -l wt_unmerged_exists (test -d $repo/.git/wtm/feat-unmerged; and echo yes; or echo no)
    set -l branch_unmerged_exists (git branch --list feat-unmerged | string trim)

    test "$wt_merged_exists" = "no" -a -z "$branch_merged_exists" -a "$wt_unmerged_exists" = "yes" -a -n "$branch_unmerged_exists"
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

    test "$wt_merged_exists" = "yes" -a -n "$branch_merged_exists"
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
