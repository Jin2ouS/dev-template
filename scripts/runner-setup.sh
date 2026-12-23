#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'USAGE'
Usage: runner-setup.sh --expect-os ID:VERSION --package NAME [--package NAME ...]
       runner-setup.sh --expect-os ID:VERSION --package NAME [--package NAME ...]
                       --reviewed NAME=VERSION [--reviewed NAME=VERSION ...] --apply

Use the package list approved for the detected OS and the project's locked tools.
The default prints the plan. Pass every reviewed package version, including
new dependencies, when applying as an administrator with existing permissions.
USAGE
}

fail() { printf 'ERROR %s\n' "$*" >&2; exit 1; }
installed() {
    [[ $(dpkg-query -W -f='${db:Status-Status}' -- "$1" 2>/dev/null) == installed ]]
}

expected=
apply=false
packages=()
reviewed=()
while (($#)); do
    case $1 in
        --expect-os|--package|--reviewed)
            [[ $# -ge 2 && $2 != --* ]] || fail "missing value for $1"
            case $1 in
                --expect-os) expected=$2 ;;
                --package)
                    [[ $2 =~ ^[a-z0-9][a-z0-9+.-]+$ ]] || fail 'invalid Debian package name'
                    packages+=("$2")
                    ;;
                --reviewed)
                    [[ $2 =~ ^[a-z0-9][a-z0-9+.-]+=[0-9][A-Za-z0-9.+:~-]*$ ]] ||
                        fail 'reviewed package requires NAME=VERSION'
                    reviewed+=("$2")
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
if $apply && ((${#reviewed[@]} == 0)); then
    fail 'apply requires the exact package versions from the reviewed plan'
fi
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

declare -A reviewed_pending=() reviewed_names=()
reused=()
for item in "${reviewed[@]}"; do
    package=${item%%=*}
    version=${item#*=}
    [[ ! ${reviewed_names[$package]+seen} ]] || fail "duplicate reviewed package $package"
    reviewed_names[$package]=1
    current=$(dpkg-query -W -f='${db:Status-Status} ${Version}' -- "$package" 2>/dev/null || true)
    if [[ $current == 'installed '* ]]; then
        [[ $current == "installed $version" ]] || fail "installed version differs from reviewed $item"
        reused+=("$package $version")
    else
        reviewed_pending[$package]=$version
    fi
done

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
    ((${#reviewed_pending[@]} == 0)) || fail 'reviewed installs are missing from the current plan'
    printf 'OK package set already installed\n'
    exit
fi

apt_options=(--no-install-recommends --no-remove --no-upgrade)
plan=$(apt-get --simulate "${apt_options[@]}" install -- "${missing[@]}" 2>/dev/null) ||
    fail 'APT could not resolve the requested package set'
if [[ -n $(awk '/^(Remv|Purg) / || /^Inst [^ ]+ \[/' <<< "$plan") ]]; then
    fail 'APT would upgrade, downgrade or remove an installed package'
fi
audit=$(dpkg --audit 2>/dev/null) || fail 'cannot audit dpkg state'
if [[ $audit ]]; then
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
planned_count=0
while read -r package version; do
    [[ $package =~ ^[a-z0-9][a-z0-9+.-]+$ && ${reviewed_pending[$package]:-} == "$version" ]] ||
        fail 'APT plan differs from the reviewed package versions'
    unset 'reviewed_pending[$package]'
    planned_count=$((planned_count + 1))
done <<< "$approved"
((planned_count > 0 && ${#reviewed_pending[@]} == 0)) ||
    fail 'reviewed installs are missing from the current plan'
[[ $EUID == 0 ]] || fail 'apply requires the existing administrator account or sudo'
[[ ! ${APT_CONFIG:-}${DPKG_ROOT:-}${DPKG_ADMINDIR:-} ]] || fail 'apply requires the standard system APT configuration'
for tool in apt-config dpkg-deb python3; do
    command -v "$tool" >/dev/null || fail "guarded installation requires $tool"
done

scratch=$(mktemp -d /tmp/mntfree-apt-XXXXXXXXXX)
trap 'rm -rf -- "$scratch"' EXIT
printf '%s\n' "$approved" > "$scratch/approved"
printf '%s\n' "${reused[@]}" > "$scratch/reused"
cat > "$scratch/check-archives.py" <<'APT_ARCHIVES'
import os
import stat
import subprocess
import sys
import tarfile
from pathlib import Path, PurePosixPath


def members(archive, option):
    with subprocess.Popen(["dpkg-deb", option, archive], stdout=subprocess.PIPE) as process:
        with tarfile.open(fileobj=process.stdout, mode="r|") as stream:
            yield from stream
        # Consume any tar padding so dpkg-deb can finish writing.
        while process.stdout.read(65536):
            pass
        if process.wait():
            raise ValueError("cannot read package archive")


def check_archives(root, archives):
    root = root.resolve(strict=True)
    paths = {}
    allowed = tuple(map(PurePosixPath, ("/usr/bin", "/usr/include", "/usr/share/doc", "/usr/share/man")))
    suffixes = (".dpkg-new", ".dpkg-tmp", ".dpkg-old", ".dpkg-dist", ".dpkg-bak")
    for archive in archives:
        for field in ("Replaces", "Breaks", "Conflicts"):
            value = subprocess.check_output(["dpkg-deb", "-f", archive, field], text=True)
            if value.strip():
                raise ValueError(f"package declares {field}")
        for member in members(archive, "--ctrl-tarfile"):
            if PurePosixPath(member.name).name in {"preinst", "postinst", "prerm", "postrm", "config", "triggers"}:
                raise ValueError("package declares a maintainer script or trigger")
        for member in members(archive, "--fsys-tarfile"):
            path = PurePosixPath(member.name)
            if path == PurePosixPath(".") and member.isdir():
                continue
            if path.is_absolute() or ".." in path.parts or any(part.endswith(suffixes) for part in path.parts):
                raise ValueError("package contains an unsafe path")
            absolute = PurePosixPath("/") / path
            if not any(
                (absolute != prefix and absolute.is_relative_to(prefix))
                or (member.isdir() and prefix.is_relative_to(absolute))
                for prefix in allowed
            ):
                raise ValueError(f"package path outside the allowed tool and documentation directories: {path}")
            if not (member.isdir() or member.isfile()):
                raise ValueError(f"package contains a link or special file: {path}")
            if path in paths and not (member.isdir() and paths[path]):
                raise ValueError(f"package payloads overlap: {path}")
            paths[path] = member.isdir()

    if not paths:
        return
    admin = root / "var/lib/dpkg"
    names = {entry.name for path in paths for entry in (*path.parents, path)}
    owned = set()
    if names:
        for file_list in (admin / "info").glob("*.list"):
            entries = file_list.read_text(errors="surrogateescape").splitlines()
            owned.update(entry for entry in entries if entry.rsplit("/", 1)[-1] in names)
    reserved = set()
    diversions = admin / "diversions"
    if diversions.exists():
        entries = diversions.read_text(errors="surrogateescape").splitlines()
        if len(entries) % 3:
            raise ValueError("cannot read dpkg diversions")
        reserved.update(value for index, value in enumerate(entries) if index % 3 != 2)
    overrides = admin / "statoverride"
    if overrides.exists():
        for line in overrides.read_text(errors="surrogateescape").splitlines():
            entry = line.split(maxsplit=3)
            if len(entry) != 4:
                raise ValueError("cannot read dpkg stat overrides")
            reserved.add(entry[3])

    # Account for older path spellings on merged-/usr installations.
    parents = {}
    for inventory in (owned, reserved):
        aliases = set()
        for entry in inventory:
            path = PurePosixPath(entry)
            if not path.is_absolute() or ".." in path.parts or path == PurePosixPath("/"):
                continue
            parent = path.parent.relative_to("/")
            if parent not in parents:
                parents[parent] = (root / parent).resolve()
            if parents[parent].is_relative_to(root):
                aliases.add(f"/{(parents[parent] / path.name).relative_to(root)}")
        inventory.update(aliases)

    for path, directory in paths.items():
        for parent in (*reversed(path.parents), path):
            if parent == PurePosixPath("."):
                continue
            target = root / parent
            is_parent = parent != path
            if is_parent and paths.get(parent) is False:
                raise ValueError(f"package writes through a non-directory payload path: {parent}")
            if f"/{parent}" in reserved:
                raise ValueError(f"package touches a diverted or overridden path: {parent}")
            try:
                mode = target.lstat().st_mode
            except FileNotFoundError:
                if f"/{parent}" in owned:
                    raise ValueError(f"package touches an owned or reserved dpkg path: {parent}")
                continue
            if not ((is_parent or directory) and stat.S_ISDIR(mode)):
                raise ValueError(f"package would overwrite or traverse an existing path: {parent}")
        if not directory and (
            f"/{path}" in owned
            or any(os.path.lexists(f"{root / path}{suffix}") for suffix in suffixes)
        ):
            raise ValueError(f"package touches an owned or reserved dpkg path: {path}")


try:
    check_archives(Path(sys.argv[1]), sys.argv[2:])
except (ValueError, OSError, tarfile.TarError, subprocess.SubprocessError) as error:
    sys.exit(str(error))
APT_ARCHIVES
hook="$scratch/guard"
cat > "$hook" <<'APT_GUARD'
#!/usr/bin/env bash
set -euo pipefail
scratch=${0%/*}
reject() { printf '%s\n' "$1" > "$scratch/rejected"; exit 1; }

# Under APT's package manager lock, check both the pending queue and the
# reviewed versions that an earlier attempt already installed.
IFS= read -r header && [[ $header == 'VERSION 3' ]] || reject 'APT hook protocol unavailable'
while IFS= read -r setting && [[ -n $setting ]]; do :; done
declare -A planned=() unpacked=()
archives=()
while read -r package version; do planned[$package]=$version; done < "$scratch/approved"
audit=$(dpkg --audit) || reject 'cannot audit dpkg state'
[[ ! $audit ]] || reject 'dpkg has pending repairs'
while read -r package version; do
    [[ $package ]] || continue
    current=$(dpkg-query -W -f='${db:Status-Status} ${Version}' -- "$package" 2>/dev/null) ||
        reject "reviewed package no longer installed: $package=$version"
    [[ $current == "installed $version" ]] ||
        reject "reviewed package changed before installation: $package=$version"
done < "$scratch/reused"
while read -r package old old_arch old_type direction new new_arch new_type action; do
    [[ $package =~ ^[a-z0-9][a-z0-9+.-]+$ && $old == - &&
       $old_arch == - && ( $new_arch == amd64 || $new_arch == all ) &&
       ${planned[$package]:-} == "$new" ]] || reject 'actual APT package or version differs from the approved new installs'
    case $action in
        '**CONFIGURE**') ;;
        /*.deb)
            [[ ! ${unpacked[$package]+seen} ]] || reject 'APT planned a duplicate unpack'
            unpacked[$package]=1
            archives+=("$action")
            ;;
        *) reject 'actual APT queue contains an unsupported package operation' ;;
    esac
done
[[ ${#unpacked[@]} == "${#planned[@]}" ]] || reject 'actual APT queue omitted an approved install'
if ! diagnostic=$(python3 "$scratch/check-archives.py" / "${archives[@]}" 2>&1); then
    reject "archive guard: $diagnostic"
fi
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
