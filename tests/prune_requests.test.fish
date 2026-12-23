# Exercise the actual CLI filters against paginated responses without network access.
source (status dirname)/../functions/wtm.fish

function gh
    echo "gh $argv" >>$repo/calls
    contains -- --paginate $argv; or return 1
    set -l index (contains -i -- --jq $argv)
    jq -r $argv[(math $index + 1)] $repo/pulls.json
    if test -f $repo/advance
        git -C $repo/.git/wtm/racing commit -qm advanced --allow-empty
        sleep 120 <$repo/.git/wtm/late/file >/dev/null &
        set -g reader $last_pid
    end
    test ! -f $repo/fail
end

function gt
    if test "$argv[1]" = auth
        echo https://git.pingcap.cn
        return
    end
    echo "gt $argv" >>$repo/calls
    contains -- --no-input $argv; and contains -- --paginate $argv; or return 1
    set -l index (contains -i -- --jq $argv)
    jq -r $argv[(math $index + 1)] $repo/pulls.json
end

function glab
    echo "glab $argv" >>$repo/calls
    contains -- --paginate $argv; or return 1
    cat $repo/requests.json
    test ! -f $repo/fail
end

set -l original $PWD
set -g repo (mktemp -d)
git init -q -b main $repo
cd $repo
git config core.hooksPath /dev/null
git config user.name Test
git config user.email test@example.com
git commit -qm initial --allow-empty
git branch release/v1
git remote add origin git@github.com:owner/project.git
set -l root $repo/.git/wtm

# The base is stale, so local Git cannot prove which patches were merged.
for name in merged closed other advanced
    git worktree add -qb $name $root/$name main
    echo $name >$root/$name/file
    git -C $root/$name add file
    git -C $root/$name commit -qm $name
end
set -l head (git rev-parse merged)
set -l closed (git rev-parse closed)
set -l other (git rev-parse other)
set -l old (git rev-parse advanced)
echo more >>$root/advanced/file
git -C $root/advanced commit -qam more

printf '[
  {"head":{"sha":"%s"},"base":{"ref":"main"},"number":1,"merged":false,"merged_at":null},
  {"head":{"sha":"%s"},"base":{"ref":"release/v1"},"number":2,"merged":true,"merged_at":"2026-01-01"}
]
[
  {"head":{"sha":"%s","ref":"refs/pull/3/head"},"base":{"ref":"main"},"number":3,"merged":true,"merged_at":"2026-01-01"},
  {"head":{"sha":"%s","ref":"advanced"},"base":{"ref":"main"},"number":4,"merged":true,"merged_at":"2026-01-01"}
]\n' $closed $other $head $old >$repo/pulls.json

@test "GitHub: preview identifies the merged PR once and keeps both branch and worktree" (
    set -l output (wtm prune --dry-run)
    string match -q '*#3*' -- $output
    and contains -- "Would remove 1 worktrees" $output
    and test -d $root/merged
    and git show-ref --verify --quiet refs/heads/merged
    and test (count (cat calls)) -eq 1
    and grep -q 'gh api .*repos/owner/project/pulls' calls
    echo $status
) = 0

touch fail
@test "GitHub: discard partial results when pagination fails" (
    wtm prune -q
    test -d $root/merged
    echo $status
) = 0
rm fail
git worktree add -qb racing $root/racing $head
git worktree add -qb late $root/late $head
touch advance
@test "GitHub: recheck the worktree head after a slow lookup" (
    wtm prune -q
    test -d $root/racing
    and test (git rev-parse racing) != "$head"
    echo $status
) = 0
rm advance
@test "GitHub: protect a worktree opened while waiting for the remote" (
    test -d $root/late
    and git show-ref --verify --quiet refs/heads/late
    echo $status
) = 0
kill $reader
wait $reader
set -e reader
git worktree add -qb merged-copy $root/merged-copy $head
@test "GitHub: clean --merged removes only the merged head" (
    wtm clean --merged -q
    test ! -d $root/merged-copy -a -d $root/closed -a -d $root/other -a -d $root/advanced
    and not git show-ref --verify --quiet refs/heads/merged-copy
    echo $status
) = 0

git remote set-url origin git@unknown.example.com:team/project.git
git worktree add -qb unknown $root/unknown $head
@test "Unknown hosts do not trigger a remote query or match another project's PRs" (
    set -l before (count (cat calls))
    wtm prune -q
    test -d $root/unknown -a (count (cat calls)) -eq $before
    echo $status
) = 0

git remote add upstream https://gitlab.com/team/sub/project.git
git config branch.release/v1.remote upstream
git config branch.release/v1.merge refs/heads/stable/v1
printf '[
  {"sha":"%s","target_branch":"stable/v1","state":"closed","iid":5},
  {"sha":"%s","target_branch":"stable/v1","state":"merged","iid":6}
]\n' $closed $other >$repo/requests.json
touch fail
@test "GitLab: discard results if glab fails even when jq succeeds" (
    wtm prune -q --base release/v1
    test -d $root/other
    echo $status
) = 0
rm fail
@test "GitLab: use the nested project and requested base, excluding closed MRs" (
    set -l output (wtm prune --base release/v1)
    string match -q '*!6*' -- $output
    and test ! -d $root/other -a -d $root/closed
    and grep -q 'glab api .*projects/team%2Fsub%2Fproject/merge_requests.*target_branch=stable/v1' calls
    echo $status
) = 0

git remote set-url origin ssh://git@git.pingcap.cn:2222/owner/project.git
git worktree add -q --detach $root/detached $head
git worktree add -q --detach $root/dirty $head
echo dirty >$root/dirty/local
@test "Gitea: match a deleted source by SHA and skip dirty detached worktrees" (
    set -l output (wtm prune)
    string match -q '*#3*' -- $output
    and test ! -d $root/detached -a -d $root/dirty -a -d $root/closed -a -d $root/advanced
    and grep -q 'gt api .*--remote origin' calls
    echo $status
) = 0

cd $root/dirty
@test "Gitea: --force still protects the current detached worktree" (
    wtm prune -q --force
    test -f $root/dirty/local
    echo $status
) = 0

cd $repo
git commit -qm diverge --allow-empty
git cherry-pick $old >/dev/null
@test "Local Git: a patch match followed by an unmatched commit is not merged" (
    __wtm_is_branch_merged advanced main
    echo $status
) = 1

cd $original
test -n "$repo"; and rm -r $repo
