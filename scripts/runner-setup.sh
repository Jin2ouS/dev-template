#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'USAGE'
Usage: runner-setup.sh --expect-os ID:VERSION --package NAME [--package NAME ...] [--apply]

Use the package list approved for the detected OS and the project's locked tools.
The default prints the plan. Apply as an administrator with existing permissions.
--allow-maintainer NAME=VERSION permits reviewed package scripts or triggers for
that exact version. Repeat to permit additional reviewed archives.
USAGE
}

fail() { printf 'ERROR %s\n' "$*" >&2; exit 1; }
installed() {
    [[ $(dpkg-query -W -f='${db:Status-Status}' -- "$1" 2>/dev/null) == installed ]]
}

expected=
apply=false
packages=()
maintainers=()
while (($#)); do
    case $1 in
        --expect-os|--package|--allow-maintainer)
            [[ $# -ge 2 && $2 != --* ]] || fail "missing value for $1"
            case $1 in
                --expect-os) expected=$2 ;;
                --package)
                    [[ $2 =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || fail 'invalid Debian package name'
                    packages+=("$2")
                    ;;
                --allow-maintainer)
                    [[ $2 =~ ^[a-z0-9][a-z0-9+.-]+=[0-9][A-Za-z0-9.+:~-]*$ ]] ||
                        fail 'maintainer allowance requires NAME=VERSION'
                    maintainers+=("${2/=/ }")
                    ;;
            esac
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
approved=$(awk '/^Inst / {sub(/^\(/, "", $3); print $2, $3}' <<< "$plan")
[[ $approved ]] || fail 'APT returned an empty installation plan'
awk '{print "PLAN install " $1 "=" $2}' <<< "$approved"
if ! $apply; then
    exit 0
fi
[[ $EUID == 0 ]] || fail 'apply requires the existing administrator account or sudo'
[[ ! ${APT_CONFIG:-} ]] || fail 'apply requires the standard system APT configuration'
for tool in apt-config dpkg-deb tar; do
    command -v "$tool" >/dev/null || fail "guarded installation requires $tool"
done

scratch=$(mktemp -d /tmp/mntfree-apt-XXXXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
printf '%s\n' "$approved" > "$scratch/approved"
printf '%s\n' "${maintainers[@]}" > "$scratch/maintainers"
hook="$scratch/guard"
cat > "$hook" <<'APT_GUARD'
#!/usr/bin/env bash
set -euo pipefail
scratch=${0%/*}
reject() { printf '%s\n' "$1" > "$scratch/rejected"; exit 1; }

# APT gives this hook the actual dpkg queue after dependency resolution and
# while holding the package manager lock. Protocol 3 supplies both versions.
IFS= read -r header && [[ $header == 'VERSION 3' ]] || reject 'APT hook protocol unavailable'
while IFS= read -r setting && [[ -n $setting ]]; do :; done
declare -A planned=() unpacked=() maintainers=()
while read -r package version; do planned[$package]=$version; done < "$scratch/approved"
while read -r package version; do
    [[ -n $package ]] || continue
    maintainers[$package]=$version
done < "$scratch/maintainers"
[[ -z $(dpkg --audit) ]] || reject 'dpkg has pending repairs'
while read -r package old old_arch old_type direction new new_arch new_type action; do
    [[ $package =~ ^[a-z0-9][a-z0-9+.-]+$ && $old == - &&
       $old_arch == - && ( $new_arch == amd64 || $new_arch == all ) &&
       ${planned[$package]:-} == "$new" ]] || reject 'actual APT package or version differs from the approved new installs'
    case $action in
        '**CONFIGURE**') ;;
        /*.deb)
            [[ ! ${unpacked[$package]+seen} ]] || reject 'APT planned a duplicate unpack'
            control=$(dpkg-deb --ctrl-tarfile "$action" | tar -tf -) ||
                reject 'cannot verify package control archive'
            if [[ $control =~ (^|[[:space:]])(\./)?(preinst|postinst|prerm|postrm|config|triggers)($|[[:space:]]) &&
                  ${maintainers[$package]:-} != "$new" ]]; then
                reject "package $package=$new declares a maintainer script or trigger; review its control archive"
            fi
            files=$(dpkg-deb --fsys-tarfile "$action" | tar -tf -) ||
                reject 'cannot verify package file archive'
            if [[ $files =~ (^|[[:space:]])(\./)?(etc/(init\.d|systemd|cron[^/]*|udev)|((usr/)?lib)/(systemd|udev|tmpfiles\.d|sysusers\.d))/ ]]; then
                reject "package $package contains service or system activation files"
            fi
            unpacked[$package]=1
            ;;
        *) reject 'actual APT queue contains an unsupported package operation' ;;
    esac
done
[[ ${#unpacked[@]} == "${#planned[@]}" ]] || reject 'actual APT queue omitted an approved install'
touch "$scratch/validated"
APT_GUARD
chmod 700 -- "$hook"
printf 'DPkg::Pre-Install-Pkgs { "%s"; };\nDPkg::Tools::Options::%s::Version "3";\n' \
    "$hook" "$hook" > "$scratch/apt.conf"
effective=$(APT_CONFIG="$scratch/apt.conf" apt-config dump) || fail 'cannot validate the APT hook configuration'
first_hook=$(awk 'tolower($1) == "dpkg::pre-install-pkgs::" {print $2; exit}' <<< "$effective")
[[ $first_hook == "\"$hook\";" ]] || fail 'APT did not load the transaction guard ahead of other hooks'

# Inherited Ubuntu needrestart hooks may report affected services but must not restart them.
if ! APT_CONFIG="$scratch/apt.conf" DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l \
    apt-get --assume-yes "${apt_options[@]}" install -- "${missing[@]}" >/dev/null 2>&1; then
    if [[ -s $scratch/rejected ]]; then
        read -r reason < "$scratch/rejected"
        fail "$reason"
    fi
    for package in "${missing[@]}"; do
        installed "$package" || printf 'MISSING %s\n' "$package" >&2
    done
    fail 'installation incomplete; review local APT diagnostics and rerun the plan'
fi
[[ -f $scratch/validated ]] || fail 'APT did not confirm the guarded installation; rerun the plan'
for package in "${missing[@]}"; do
    installed "$package" || fail "installation did not provide $package"
done
printf 'OK installed requested missing package set\n'
