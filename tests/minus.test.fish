# Test suite for wtm - (switch to previous worktree)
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

    # Create two feature worktrees
    mkdir -p $tmp/.git/wtm
    git -C $tmp checkout -b feat-1 >/dev/null 2>&1
    git -C $tmp checkout main >/dev/null 2>&1
    git -C $tmp worktree add $tmp/.git/wtm/feat-1 feat-1 >/dev/null 2>&1

    git -C $tmp checkout -b feat-2 >/dev/null 2>&1
    git -C $tmp checkout main >/dev/null 2>&1
    git -C $tmp worktree add $tmp/.git/wtm/feat-2 feat-2 >/dev/null 2>&1

    echo $tmp
end

function cleanup_test_repo -a tmp
    test -n "$tmp" -a -d "$tmp"
    and rm -r $tmp
end

# Test 1: wtm - without previous worktree returns error
set -l repo (setup_test_repo)
set -l orig_pwd $PWD
cd $repo

@test "wtm -: returns error when no previous worktree exists" (
    wtm - 2>/dev/null
    test $status -ne 0
    echo $status
) = 0

# Test 2: wtm open then wtm - toggles between worktrees
@test "wtm -: switches back to previous worktree and toggles" (
    # From main, open feat-1
    wtm open feat-1 -q
    set -l in_feat_1 (test "$PWD" = (path resolve "$repo/.git/wtm/feat-1"); and echo yes; or echo no)

    # wtm - back to main
    wtm - -q
    set -l back_in_main (test "$PWD" = (path resolve "$repo"); and echo yes; or echo no)

    # wtm - toggles back to feat-1
    wtm - -q
    set -l toggled_to_feat_1 (test "$PWD" = (path resolve "$repo/.git/wtm/feat-1"); and echo yes; or echo no)

    test "$in_feat_1" = "yes" -a "$back_in_main" = "yes" -a "$toggled_to_feat_1" = "yes"
    echo $status
) = 0

# Test 3: wtm open - also switches to previous worktree
@test "wtm open -: works as alias for wtm -" (
    # Currently in feat-1, open feat-2
    wtm open feat-2 -q
    set -l in_feat_2 (test "$PWD" = (path resolve "$repo/.git/wtm/feat-2"); and echo yes; or echo no)

    # wtm open - back to feat-1
    wtm open - -q
    set -l back_in_feat_1 (test "$PWD" = (path resolve "$repo/.git/wtm/feat-1"); and echo yes; or echo no)

    test "$in_feat_2" = "yes" -a "$back_in_feat_1" = "yes"
    echo $status
) = 0

# Test 4: wtm main records previous worktree
@test "wtm main: records previous worktree for wtm -" (
    # Currently in feat-1
    wtm main -q
    set -l in_main (test "$PWD" = (path resolve "$repo"); and echo yes; or echo no)

    wtm - -q
    set -l back_in_feat_1 (test "$PWD" = (path resolve "$repo/.git/wtm/feat-1"); and echo yes; or echo no)

    test "$in_main" = "yes" -a "$back_in_feat_1" = "yes"
    echo $status
) = 0

# Test 5: previous worktree deleted returns error
@test "wtm -: returns error if previous worktree was removed" (
    wtm open feat-2 -q
    # Now in feat-2, previous is feat-1
    # Remove feat-1 worktree
    git worktree remove (path resolve "$repo/.git/wtm/feat-1") >/dev/null 2>&1

    wtm - 2>/dev/null
    test $status -ne 0
    echo $status
) = 0

cd $orig_pwd
cleanup_test_repo $repo
