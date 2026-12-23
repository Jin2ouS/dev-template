#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'USAGE'
Usage: runner-preflight.sh verify|browser|publish|deploy [options]
  --full                 Include the full runner tool inventory
  --tool NAME            Require an additional executable (repeatable)
  --package NAME         Check an installed Debian package (repeatable)
  --chromium PATH        Inspect a locked Chromium executable (repeatable)
  --launch-chromium      Also start each supplied Chromium on a private loopback port
  --docker               Verify Engine and Compose without starting services
  --unshare              Run a disposable user/network namespace probe
  --smoke IMAGE          Start isolated Compose using a local pinned BusyBox image
  --probe-auth           Perform only the explicitly selected authenticated reads
  --github OWNER/REPO    Select a GitHub repository read
  --job-id ID            Also read an official GitHub Actions job log (discard content)
  --manifest IMAGE       Select a local GHCR manifest read by digest
  --ssh HOST             Select a read through an existing SSH host configuration
  --ssh-manifest IMAGE   Also read a GHCR digest from the SSH target
USAGE
}

die() { printf 'ERROR %s\n' "$*" >&2; exit 2; }
report() {
    local status=$1
    shift
    printf '%s %s\n' "$status" "$*"
    case $status in MISSING|PERMISSION|NETWORK|ERROR) failed=1 ;; esac
}

[[ $# -gt 0 ]] || { usage >&2; exit 2; }
case $1 in
    verify|browser|publish|deploy) profile=$1; shift ;;
    --help) usage; exit ;;
    *) usage >&2; exit 2 ;;
esac

failed=0
full=false
with_docker=false
with_unshare=false
launch=false
auth=false
smoke_image=
github_repo=
job_id=
manifest=
ssh_host=
ssh_manifest=
tools=(bash git python3 curl)
packages=()
browsers=()
while (($#)); do
    case $1 in
        --full) full=true ;;
        --docker) with_docker=true ;;
        --unshare) with_unshare=true ;;
        --launch-chromium) launch=true ;;
        --probe-auth) auth=true ;;
        --tool|--package|--chromium|--smoke|--github|--job-id|--manifest|--ssh|--ssh-manifest)
            [[ $# -ge 2 && -n $2 && $2 != --* ]] || die "missing value for $1"
            case $1 in
                --tool) [[ $2 =~ ^[A-Za-z0-9][A-Za-z0-9+_.-]*$ ]] || die 'invalid tool'; tools+=("$2") ;;
                --package) [[ $2 =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || die 'invalid package'; packages+=("$2") ;;
                --chromium) browsers+=("$2") ;;
                --smoke) smoke_image=$2; with_docker=true ;;
                --github) github_repo=$2 ;;
                --job-id) job_id=$2 ;;
                --manifest) manifest=$2 ;;
                --ssh) ssh_host=$2 ;;
                --ssh-manifest) ssh_manifest=$2 ;;
            esac
            shift
            ;;
        *) die "unknown option $1" ;;
    esac
    shift
done

image_pattern='^[a-z0-9]+([._/-][a-z0-9]+)*@sha256:[0-9a-f]{64}$'
[[ ! $github_repo || $github_repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || die 'invalid GitHub repository'
[[ ! $job_id || ( $github_repo && $job_id =~ ^[1-9][0-9]*$ ) ]] || die 'job ID requires a GitHub repository'
[[ ! $ssh_host || $ssh_host =~ ^[A-Za-z0-9][A-Za-z0-9._@-]*$ ]] || die 'invalid SSH destination'
[[ ! $ssh_manifest || $ssh_host ]] || die 'SSH manifest requires an SSH destination'
for image in "$manifest" "$ssh_manifest"; do
    [[ ! $image || ( $image == ghcr.io/* && $image =~ $image_pattern ) ]] || die 'GHCR image must be pinned by digest'
done
[[ ! $smoke_image || ( $smoke_image == docker.io/library/busybox@* && $smoke_image =~ $image_pattern ) ]] ||
    die 'smoke requires a pinned docker.io/library/busybox image'
if $launch && ((${#browsers[@]} == 0)); then
    die 'Chromium launch requires a locked executable'
fi
if $auth && [[ ! $github_repo && ! $manifest && ! $ssh_host ]]; then
    die 'select at least one authenticated read'
fi

if $full; then
    tools+=(node npm gh jq unzip ssh realpath flock)
    packages+=(ca-certificates coreutils)
fi
case $profile in
    browser) tools+=(node npm ldd od) ;;
    publish) tools+=(gh jq); with_docker=true ;;
    deploy) tools+=(ssh); with_docker=true ;;
esac
(("${#browsers[@]}" == 0)) || tools+=(ldd od realpath)
$with_unshare && tools+=(unshare ip)
[[ ! $github_repo ]] || tools+=(gh)
[[ ! $ssh_host ]] || tools+=(ssh)
[[ ! $manifest ]] || tools+=(docker)

[[ $(uname -sm) == 'Linux x86_64' && -r /etc/os-release ]] || die 'expected Linux x64'
# shellcheck disable=SC1091
. /etc/os-release
report INFO "profile=$profile os=${ID:-unknown}:${VERSION_ID:-unknown} arch=$(uname -m) user=$(id -un) uid=$EUID"
report INFO "utc=$(date -u +%FT%TZ) timezone=$(date +%z)"
if command -v dpkg >/dev/null; then
    architecture=$(dpkg --print-architecture)
    if [[ $architecture == amd64 ]]; then
        report OK "dpkg architecture $architecture"
    else
        report ERROR "unexpected dpkg architecture $architecture"
    fi
fi
if [[ -w /tmp && -x /tmp && -w . && -x . ]]; then
    report OK 'temporary and working directories are accessible'
else
    report PERMISSION 'temporary or working directory is inaccessible'
fi
df -Pk -- /tmp . || report ERROR 'filesystem capacity unavailable'

declare -A checked=()
for tool in "${tools[@]}"; do
    [[ ! ${checked[$tool]+seen} ]] || continue
    checked[$tool]=1
    if ! path=$(type -P -- "$tool"); then
        report MISSING "$tool"
        continue
    fi
    case $tool in
        ssh) version=$(ssh -V 2>&1) || version= ;;
        unzip) version=$(unzip -v 2>/dev/null) || version= ;;
        bash|git|python3|curl|node|npm|gh|jq|realpath|flock|unshare|docker|ldd|od)
            version=$("$path" --version 2>/dev/null) || version= ;;
        ip) version=$(ip -V 2>/dev/null) || version= ;;
        *) report OK "$tool path=$path"; continue ;;
    esac
    if [[ $version ]]; then
        report OK "$tool path=$path ${version%%$'\n'*}"
    else
        report ERROR "$tool version unavailable"
    fi
done
if [[ ${checked[jq]+seen} ]] && type -P jq >/dev/null; then
    printf '%s\n' '{"ok":true}' | jq -e '.ok == true' >/dev/null || report ERROR 'jq JSON filter'
fi
for package in "${packages[@]}"; do
    if version=$(dpkg-query -W -f='${db:Status-Status} ${Version}' -- "$package" 2>/dev/null) &&
       [[ $version == 'installed '* ]]; then
        report OK "package $package ${version#installed }"
    else
        report MISSING "package $package"
    fi
done
if $full && [[ ! -s /etc/ssl/certs/ca-certificates.crt ]]; then
    report MISSING 'system CA bundle'
fi
if [[ ${checked[python3]+seen} ]] && type -P python3 >/dev/null; then
    if version=$(python3 -m pip --version 2>/dev/null); then
        report OK "$version"
    elif $full; then
        report MISSING 'python3 -m pip'
    else
        report UNVERIFIED 'python3 -m pip unavailable; use the approved project interpreter'
    fi
fi

probe_read() {
    local name=$1 diagnostic
    shift
    if diagnostic=$(LC_ALL=C "$@" 2>&1 >/dev/null); then
        report OK "$name"
        return 0
    fi
    # Examine only diagnostics. Never emit responses, auth config, or raw stderr.
    case ${diagnostic,,} in
        *'permission denied'*|*'unauthorized'*|*'forbidden'*|*'authentication'*|*'http 401'*|*'http 403'*|*'denied:'*|*'login'*|*'gh_token'*|*'host key verification failed'*)
            report PERMISSION "$name" ;;
        *'timed out'*|*'could not resolve'*|*'no such host'*|*'connection refused'*|*'no route to host'*|*'network is unreachable'*)
            report NETWORK "$name" ;;
        *) report ERROR "$name (read failed; status could not be classified)" ;;
    esac
    return 1
}

if $with_docker && ! type -P docker >/dev/null; then
    report MISSING 'Docker executable'
elif $with_docker; then
    if context=$(docker context show 2>/dev/null); then
        report OK "Docker context $context"
    else
        report ERROR 'Docker context unavailable'
    fi
    if probe_read 'Docker Engine access' docker info --format '{{.ServerVersion}}'; then
        report OK "Docker Engine $(docker version --format '{{.Server.Version}}')"
    fi
    if version=$(docker compose version --short 2>/dev/null) &&
       printf 'services:\n  probe:\n    image: busybox\n    ports: ["127.0.0.1::8080"]\n' |
       docker compose --env-file /dev/null -f - --project-name mntfree-config-probe config --quiet >/dev/null 2>&1; then
        report OK "Docker Compose $version config"
    else
        report ERROR 'Docker Compose config'
    fi
fi

launch_browser() (
    local executable=$1 directory pid port line
    directory=$(mktemp -d /tmp/mntfree-chromium-XXXXXXXXXX) || exit 1
    trap 'if [[ ${pid:-} ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi; rm -rf -- "$directory"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    "$executable" --headless --disable-gpu --disable-background-networking --no-first-run \
        --remote-debugging-address=127.0.0.1 --remote-debugging-port=0 \
        --user-data-dir="$directory" about:blank >/dev/null 2>&1 &
    pid=$!
    for ((line = 0; line < 100; line++)); do
        kill -0 "$pid" 2>/dev/null || exit 1
        if [[ -s $directory/DevToolsActivePort ]] &&
           read -r port < "$directory/DevToolsActivePort" &&
           [[ $port =~ ^[0-9]{1,5}$ ]] &&
           curl --disable --noproxy '*' --fail --silent --max-time 2 \
               "http://127.0.0.1:$port/json/version" >/dev/null; then
            exit 0
        fi
        sleep 0.1
    done
    exit 1
)

if [[ $profile == browser && ${#browsers[@]} == 0 ]]; then
    report UNVERIFIED 'supply the project-locked Chromium and/or headless shell executable'
fi
for executable in "${browsers[@]}"; do
    if [[ $executable != /* || ! -f $executable || ! -x $executable ]]; then
        report MISSING 'locked Chromium executable (use its absolute Linux path)'
        continue
    fi
    if [[ $(od -An -tx1 -N4 -- "$executable") != ' 7f 45 4c 46' ]] ||
       ! libraries=$(LC_ALL=C ldd "$executable" 2>/dev/null); then
        report ERROR "Chromium shared library inspection $executable"
        continue
    fi
    missing=$(awk '$2 == "=>" && $3 == "not" && $4 == "found" {print $1}' <<< "$libraries")
    if [[ $missing ]]; then
        while IFS= read -r library; do report MISSING "Chromium shared library $library"; done <<< "$missing"
        continue
    fi
    report OK "Chromium shared libraries $executable"
    if $launch; then
        if launch_browser "$executable"; then
            report OK 'Chromium loopback launch'
        else
            report ERROR 'Chromium launch (check the locked browser and existing sandbox permissions)'
        fi
    fi
done
if $with_unshare; then
    if unshare --user --map-root-user --net ip link set lo up >/dev/null 2>&1; then
        report OK 'unshare private loopback network'
    else
        report PERMISSION 'unshare private loopback network'
    fi
fi

if $auth; then
    export GH_PROMPT_DISABLED=1
    if [[ $github_repo ]]; then
        if probe_read 'GitHub repository read' gh api "repos/$github_repo" && [[ $job_id ]]; then
            probe_read 'GitHub Actions original job log read' gh api "repos/$github_repo/actions/jobs/$job_id/logs" || true
        fi
    fi
    if [[ $manifest ]]; then
        probe_read 'GHCR manifest read' docker manifest inspect "$manifest" || true
    fi
    if [[ $ssh_host ]]; then
        ssh_options=(-T -o BatchMode=yes -o StrictHostKeyChecking=yes -o UpdateHostKeys=no -o ConnectTimeout=10)
        if probe_read 'SSH existing access' ssh "${ssh_options[@]}" -- "$ssh_host" true && [[ $ssh_manifest ]]; then
            probe_read 'GHCR manifest read on SSH target' ssh "${ssh_options[@]}" -- "$ssh_host" \
                docker manifest inspect "$ssh_manifest" || true
        fi
    fi
elif [[ $github_repo || $manifest || $ssh_host || $profile == publish || $profile == deploy ]]; then
    report UNVERIFIED 'authenticated reads require explicit targets and --probe-auth'
fi

compose_smoke() (
    local cleanup scope project endpoint address url try result
    cleanup="$(dirname -- "${BASH_SOURCE[0]}")/runner-cleanup.sh"
    bash "$cleanup" check || return 1
    endpoint=${DOCKER_HOST:-}
    if [[ ${DOCKER_CONTEXT:-} || ! $endpoint ]]; then
        endpoint=$(docker context inspect --format '{{.Endpoints.docker.Host}}' 2>/dev/null) || return 1
    fi
    [[ $endpoint == unix://* ]] || { printf 'ERROR smoke requires a local Unix Docker socket\n'; return 1; }
    docker image inspect "$smoke_image" >/dev/null 2>&1 ||
        { printf 'MISSING pinned BusyBox image in the existing Docker cache\n'; return 1; }
    scope=$(bash "$cleanup" init --docker) || return 1
    trap 'result=$?; bash "$cleanup" cleanup "$scope" --apply || exit 1; exit "$result"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    if [[ ${MNTFREE_SCOPE_JOURNAL:-} ]]; then
        printf '%s\n' "$scope" >> "$MNTFREE_SCOPE_JOURNAL" || return 1
    fi
    project=${scope##*/}
    local -a compose=(docker compose --env-file /dev/null --project-directory "$scope"
        --project-name "$project" --file "$scope/compose.yaml")
    cat > "$scope/compose.yaml" <<COMPOSE || return 1
services:
  web:
    image: $smoke_image
    command: ['sh', '-ec', 'printf runner-smoke >/www/index.html; exec httpd -f -p 8080 -h /www']
    ports: ['127.0.0.1::8080']
    volumes: ['web:/www']
    labels:
      io.mntfree.runner.scope: $project
networks:
  default:
    labels:
      io.mntfree.runner.scope: $project
volumes:
  web:
    labels:
      io.mntfree.runner.scope: $project
COMPOSE
    "${compose[@]}" up --detach --no-build --pull never >/dev/null 2>&1 || return 1
    address=$("${compose[@]}" port web 8080 2>/dev/null) || return 1
    [[ $address =~ ^127\.0\.0\.1:[1-9][0-9]{0,4}$ ]] || return 1
    url="http://$address/"
    for ((try = 0; try < 50; try++)); do
        if [[ $(curl --disable --noproxy '*' --fail --silent --max-time 2 "$url") == runner-smoke ]]; then
            printf 'OK Compose smoke project=%s address=%s\n' "$project" "$address"
            return 0
        fi
        sleep 0.1
    done
    return 1
)

if [[ $smoke_image ]]; then
    if ((failed)); then
        report UNVERIFIED 'Compose smoke skipped because preflight failed'
    else
        compose_smoke || report ERROR 'Compose smoke'
    fi
fi
exit "$failed"
