#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'USAGE'
Usage:
  runner-cleanup.sh init [--docker]
  runner-cleanup.sh cleanup SCOPE [--apply]
  runner-cleanup.sh check

Set GITHUB_REPOSITORY, GITHUB_RUN_ID, GITHUB_RUN_ATTEMPT and GITHUB_JOB.
init prints an owned Linux /tmp directory. Its basename is the Compose
project and the value of the io.mntfree.runner.scope label.
Docker containers, networks and named volumes must carry both labels.
cleanup lists its actions unless --apply is supplied.
USAGE
}

fail() { printf 'ERROR %s\n' "$*" >&2; exit 1; }

[[ $# -gt 0 ]] || { usage >&2; exit 2; }
[[ $1 != --help ]] || { usage; exit; }
[[ $(uname -s) == Linux ]] || fail 'a Linux temporary filesystem is required'
for tool in stat realpath flock rm; do
    command -v "$tool" >/dev/null || fail "scope cleanup requires $tool"
done
[[ -r /proc/self/mountinfo && -r /proc/sys/kernel/random/uuid ]] ||
    fail 'scope cleanup requires Linux procfs'

repo=${GITHUB_REPOSITORY:-}
run=${GITHUB_RUN_ID:-}
attempt=${GITHUB_RUN_ATTEMPT:-}
job=${GITHUB_JOB:-}
[[ $repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ &&
   $run =~ ^[1-9][0-9]{0,19}$ && $attempt =~ ^[1-9][0-9]{0,8}$ &&
   $job =~ ^[A-Za-z0-9_-]+$ ]] || fail 'repository, run, attempt and job identity are required'

prefix="mntfree-${run}-${attempt}-"
owner_label=io.mntfree.runner.scope
compose_label=com.docker.compose.project

docker_identity() {
    local identity
    identity=$(docker info --format '{{.ID}}' 2>/dev/null) || return 1
    [[ $identity =~ ^[A-Za-z0-9:-]+$ ]] || return 1
    printf '%s\n' "$identity"
}

case $1 in
    check)
        [[ $# == 1 ]] || fail 'usage: check'
        exit
        ;;
    init)
        [[ $# == 1 || ( $# == 2 && $2 == --docker ) ]] || fail 'usage: init [--docker]'
        daemon=none
        if [[ $# == 2 ]]; then
            daemon=$(docker_identity) || fail 'Docker daemon identity unavailable'
        fi
        umask 077
        case $(stat -f -c %T -- /tmp) in
            ext2/ext3|xfs|btrfs|tmpfs|overlayfs|zfs) ;;
            *) fail '/tmp must be on a local Linux filesystem' ;;
        esac
        read -r uuid < /proc/sys/kernel/random/uuid
        scope="/tmp/${prefix}$uuid"
        mkdir -m 700 -- "$scope" || fail 'cannot allocate scope'
        if ! printf '%s\n' "$repo" "$run" "$attempt" "$job" "$daemon" > "$scope/.runner-owner"; then
            rm -f -- "$scope/.runner-owner"
            rmdir -- "$scope"
            fail "cannot write ownership record in $scope"
        fi
        printf '%s\n' "$scope"
        exit
        ;;
    cleanup)
        [[ $# == 2 || ( $# == 3 && $3 == --apply ) ]] || fail 'usage: cleanup SCOPE [--apply]'
        scope=$2
        apply=false
        [[ $# == 2 ]] || apply=true
        ;;
    *) usage >&2; exit 2 ;;
esac

project=${scope#/tmp/}
[[ $project =~ ^${prefix}[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$ ]] ||
    fail 'scope must be a generated /tmp directory for this run and attempt'
[[ ! -L $scope ]] || fail 'scope is a symbolic link'
if [[ ! -e $scope ]]; then
    printf 'OK scope already absent\n'
    exit
fi
[[ -d $scope && $(realpath -e -- "$scope") == "$scope" &&
   $(stat -c '%u:%a' -- "$scope") == "$EUID:700" ]] || fail 'scope owner, mode or path differs'
exec {scope_fd}< "$scope"
flock -x "$scope_fd"
[[ -e $scope ]] || exit 0
[[ $(stat -Lc '%d:%i' -- "/proc/$$/fd/$scope_fd") == "$(stat -c '%d:%i' -- "$scope")" ]] ||
    fail 'scope changed before cleanup'
marker="$scope/.runner-owner"
[[ -f $marker && ! -L $marker && $(stat -c '%u:%a:%h' -- "$marker") == "$EUID:600:1" ]] ||
    fail 'scope ownership record is invalid'
mapfile -t owner < "$marker"
[[ ${#owner[@]} == 5 && ${owner[0]} == "$repo" && ${owner[1]} == "$run" &&
   ${owner[2]} == "$attempt" && ${owner[3]} == "$job" && -n ${owner[4]} ]] ||
    fail 'scope belongs to a different repository or job'

# Even a bind mount on the same filesystem must survive filesystem cleanup.
while read -r _ _ _ _ mountpoint _; do
    case "$mountpoint" in
        "$scope"|"$scope/"*) fail 'scope contains a mount point' ;;
    esac
done < /proc/self/mountinfo

clean_resources() {
    local kind=$1
    shift
    local objects object before after labels expected
    local -a remove_flags=()
    if [[ $kind == container ]]; then
        remove_flags=(-f)
        before='.Config.Labels'
    else
        before='.Labels'
    fi
    expected="$project $project"
    objects=$(docker "$kind" ls "$@" --filter "label=$compose_label=$project" \
        --filter "label=$owner_label=$project" --quiet 2>/dev/null) || {
        printf 'ERROR %s inventory unavailable\n' "$kind" >&2
        return 1
    }
    after=0
    while IFS= read -r object; do
        [[ -n $object ]] || continue
        if [[ $kind == volume ]]; then
            [[ $object =~ ^${project}_[A-Za-z0-9_.-]+$ ]] || { after=1; continue; }
        else
            [[ $object =~ ^[0-9a-f]{64}$ ]] || { after=1; continue; }
        fi
        labels=$(docker "$kind" inspect --format \
            "{{index $before \"$compose_label\"}} {{index $before \"$owner_label\"}}" -- "$object" 2>/dev/null) || {
            printf 'ERROR cannot verify %s ownership\n' "$kind" >&2
            after=1
            continue
        }
        if [[ $labels != "$expected" ]]; then
            printf 'ERROR %s labels differ\n' "$kind" >&2
            after=1
            continue
        fi
        if ! $apply; then
            printf 'PLAN remove %s %s\n' "$kind" "$object"
        elif docker "$kind" rm "${remove_flags[@]}" -- "$object" >/dev/null 2>&1; then
            printf 'OK removed %s %s\n' "$kind" "$object"
        else
            printf 'ERROR could not remove %s %s\n' "$kind" "$object" >&2
            after=1
        fi
    done <<< "$objects"
    return "$after"
}

if [[ ${owner[4]} != none ]]; then
    [[ $(docker_identity) == "${owner[4]}" ]] || fail 'Docker daemon differs or is unavailable'
    failed=0
    clean_resources container --all --no-trunc || failed=1
    clean_resources network --no-trunc || failed=1
    clean_resources volume || failed=1
    [[ $failed == 0 ]] || fail "remaining resources can be retried with $scope"
fi
if $apply; then
    rm -rf --one-file-system -- "$scope"
    printf 'OK removed %s\n' "$scope"
else
    printf 'PLAN remove %s\n' "$scope"
fi
