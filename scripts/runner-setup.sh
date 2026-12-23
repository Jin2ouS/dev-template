#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'USAGE'
Usage: runner-setup.sh --expect-os ID:VERSION --package NAME [--package NAME ...] [--apply]

Use the package list approved for the detected OS and the project's locked tools.
The default prints the plan. Apply as an administrator with existing permissions.
USAGE
}

fail() { printf 'ERROR %s\n' "$*" >&2; exit 1; }
installed() {
    [[ $(dpkg-query -W -f='${db:Status-Status}' -- "$1" 2>/dev/null) == installed ]]
}

expected=
apply=false
packages=()
while (($#)); do
    case $1 in
        --expect-os|--package)
            [[ $# -ge 2 && $2 != --* ]] || fail "missing value for $1"
            if [[ $1 == --expect-os ]]; then
                expected=$2
            else
                [[ $2 =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || fail 'invalid Debian package name'
                packages+=("$2")
            fi
            shift
            ;;
        --apply) apply=true ;;
        --help) usage; exit ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done
[[ -n $expected && ${#packages[@]} -gt 0 ]] || { usage >&2; exit 2; }
[[ $(uname -sm) == 'Linux x86_64' && -r /etc/os-release ]] || fail 'expected Linux x64'
for tool in dpkg dpkg-query apt-cache apt-get awk; do
    command -v "$tool" >/dev/null || fail "package planning requires $tool"
done
# shellcheck disable=SC1091
. /etc/os-release
case ${ID:-} in
    debian|ubuntu) ;;
    *) fail 'only Debian and Ubuntu are supported' ;;
esac
[[ ${ID}:${VERSION_ID:-} == "$expected" && $(dpkg --print-architecture) == amd64 ]] ||
    fail "OS or architecture differs from approved package list (detected ${ID}:${VERSION_ID:-unknown})"
export LC_ALL=C

declare -A seen=()
missing=()
unavailable=false
for package in "${packages[@]}"; do
    [[ ! ${seen[$package]+seen} ]] || continue
    seen[$package]=1
    if installed "$package"; then
        printf 'OK installed %s\n' "$package"
        continue
    fi
    candidate=$(apt-cache policy "$package" 2>/dev/null | awk '$1 == "Candidate:" {print $2}') ||
        fail "APT metadata unavailable for $package"
    if [[ -z $candidate || $candidate == '(none)' ]]; then
        printf 'MISSING no APT candidate %s\n' "$package" >&2
        unavailable=true
    fi
    missing+=("$package")
done
$unavailable && fail 'review repository metadata or the approved package list'
if ((${#missing[@]} == 0)); then
    printf 'OK package set already installed\n'
    exit
fi

apt_options=(--no-install-recommends --no-remove --no-upgrade)
plan=$(apt-get --simulate "${apt_options[@]}" install -- "${missing[@]}" 2>/dev/null) ||
    fail 'APT could not resolve the requested package set'
if [[ -n $(awk '/^(Remv|Purg) / || /^Inst [^ ]+ \[/' <<< "$plan") ]]; then
    fail 'APT would upgrade, downgrade or remove an installed package'
fi
if [[ $(dpkg --audit 2>/dev/null) ]]; then
    fail 'APT has pending package repairs outside this installation'
fi
if [[ -n $(awk '/^Conf / {print $2}' <<< "$plan" | while IFS= read -r name; do
    installed "$name" && printf '%s\n' "$name"
done) ]]; then
    fail 'APT would configure an already installed package'
fi
awk '/^Inst / {print "PLAN install " $2}' <<< "$plan"
if ! $apply; then
    exit 0
fi
[[ $EUID == 0 ]] || fail 'apply requires the existing administrator account or sudo'
if ! DEBIAN_FRONTEND=noninteractive apt-get --assume-yes "${apt_options[@]}" \
    install -- "${missing[@]}" >/dev/null 2>&1; then
    for package in "${missing[@]}"; do
        installed "$package" || printf 'MISSING %s\n' "$package" >&2
    done
    fail 'installation incomplete; review local APT diagnostics and rerun the plan'
fi
for package in "${missing[@]}"; do
    installed "$package" || fail "installation did not provide $package"
done
printf 'OK installed requested missing package set\n'
