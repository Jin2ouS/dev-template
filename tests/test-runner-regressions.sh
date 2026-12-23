#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
[[ $# == 1 ]]
image=$1
scratch=$(mktemp -d /tmp/mntfree-regressions-XXXXXXXXXX)

export GITHUB_REPOSITORY=${GITHUB_REPOSITORY:-local/dev-template}
export GITHUB_RUN_ID=${GITHUB_RUN_ID:-$$}
export GITHUB_RUN_ATTEMPT=${GITHUB_RUN_ATTEMPT:-1}
export GITHUB_JOB=${GITHUB_JOB:-runner_contract_test}
export MNTFREE_SCOPE_JOURNAL=${MNTFREE_SCOPE_JOURNAL:-"$scratch/scopes"}
trap 'result=$?; if [[ $MNTFREE_SCOPE_JOURNAL == "$scratch/scopes" ]]; then
    bash tests/test-runner.sh --cleanup-fixtures || result=1
fi; rm -rf -- "$scratch"; exit "$result"' EXIT
start_count=0
if [[ -f $MNTFREE_SCOPE_JOURNAL ]]; then
    start_count=$(wc -l < "$MNTFREE_SCOPE_JOURNAL")
fi

mkdir "$scratch/no-flock"
for tool in bash git python3 curl docker uname date df dirname stat realpath rm; do
    ln -s -- "$(type -P "$tool")" "$scratch/no-flock/$tool"
done
if PATH="$scratch/no-flock" bash scripts/runner-preflight.sh verify --smoke "$image" \
    > "$scratch/preflight" 2>&1; then
    exit 1
fi
grep -Fx 'ERROR scope cleanup requires flock' "$scratch/preflight"
if [[ -e $MNTFREE_SCOPE_JOURNAL ]]; then
    [[ $(wc -l < "$MNTFREE_SCOPE_JOURNAL") == "$start_count" ]]
fi
printf 'OK smoke stopped before creating a Docker scope when flock was missing\n'

export REAL_DOCKER
REAL_DOCKER=$(type -P docker)
mkdir "$scratch/fail-port"
cat > "$scratch/fail-port/docker" <<'DOCKER'
#!/usr/bin/env bash
if [[ $1 == compose ]]; then
    for argument in "$@"; do
        if [[ $argument == port ]]; then
            printf 'test: injected port lookup failure\n' >&2
            exit 27
        fi
    done
fi
exec "$REAL_DOCKER" "$@"
DOCKER
chmod +x "$scratch/fail-port/docker"
if PATH="$scratch/fail-port:$PATH" bash tests/test-runner.sh "$image" > "$scratch/fixture-log" 2>&1; then
    exit 1
fi
grep -Fx 'test: injected port lookup failure' "$scratch/fixture-log"
mapfile -t scopes < "$MNTFREE_SCOPE_JOURNAL"
[[ ${#scopes[@]} == "$((start_count + 3))" ]]
for scope in "${scopes[@]:start_count}"; do
    [[ ! -e $scope ]]
    project=${scope##*/}
    [[ -z $(docker container ls -aq --filter "label=com.docker.compose.project=$project") ]]
    [[ -z $(docker network ls -q --filter "label=com.docker.compose.project=$project") ]]
    [[ -z $(docker volume ls -q --filter "label=com.docker.compose.project=$project") ]]
done
printf 'OK fixture port failure left no test containers, networks, volumes or scopes\n'

# Exercise the same hook executable that setup passes to APT. A local archive
# and synthetic queue isolate package resolution changes from the host dpkg state.
awk '/^cat > "\$hook" <<.APT_GUARD./ {copy=1; next} /^APT_GUARD$/ {copy=0} copy' \
    scripts/runner-setup.sh > "$scratch/guard"
awk '/^cat > "\$scratch\/check-archives.py" <<.APT_ARCHIVES./ {copy=1; next} /^APT_ARCHIVES$/ {copy=0} copy' \
    scripts/runner-setup.sh > "$scratch/check-archives.py"
[[ -s $scratch/guard && -s $scratch/check-archives.py ]]
if bash scripts/runner-setup.sh --expect-os ubuntu:26.04 --package bash --apply > "$scratch/reviewed-log" 2>&1; then
    exit 1
fi
grep -F 'apply requires the exact package versions from the reviewed plan' "$scratch/reviewed-log"
mkdir "$scratch/reviewed-bin"
printf '#!/usr/bin/env bash\nprintf "  Candidate: 1.1\\n"\n' > "$scratch/reviewed-bin/apt-cache"
printf '#!/usr/bin/env bash\n[[ $1 == --simulate ]] || exit 91\nprintf "Inst mntfree-fixture-plan (1.1 fixture [amd64])\\n"\n' \
    > "$scratch/reviewed-bin/apt-get"
chmod +x "$scratch/reviewed-bin/"*
# shellcheck disable=SC1091
. /etc/os-release
if PATH="$scratch/reviewed-bin:$PATH" bash scripts/runner-setup.sh --expect-os "$ID:$VERSION_ID" \
    --package mntfree-fixture-plan --reviewed mntfree-fixture-plan=1.0 --apply > "$scratch/reviewed-log" 2>&1; then
    exit 1
fi
grep -Fx 'ERROR APT plan differs from the reviewed package versions' "$scratch/reviewed-log"
mkdir -p "$scratch/package/DEBIAN"
printf 'Package: mntfree-test\nVersion: 1.0\nArchitecture: all\nMaintainer: Fixture <fixture@example.invalid>\nDescription: fixture\n' \
    > "$scratch/package/DEBIAN/control"
dpkg-deb --root-owner-group --build "$scratch/package" "$scratch/fixture.deb" >/dev/null
printf 'mntfree-test 1.0\n' > "$scratch/approved"
good_action="mntfree-test - - none < 1.0 all none $scratch/fixture.deb"
bad_dependency="unexpected-dependency 1.0 amd64 none < 2.0 amd64 none $scratch/fixture.deb"
guard() {
    { printf 'VERSION 3\n\n'; printf '%s\n' "$@"; } | bash "$scratch/guard"
}
if guard "$good_action" "$bad_dependency"; then exit 1; fi
[[ ! -e $scratch/validated ]]
grep -Fx 'actual APT package or version differs from the approved new installs' "$scratch/rejected"
guard "$good_action" 'mntfree-test - - none < 1.0 all none **CONFIGURE**'
[[ -f $scratch/validated ]]
printf 'OK APT guard rejected the changed dependency queue and accepted the exact new install\n'

rm -- "$scratch/validated"
printf '#!/bin/sh\nexit 0\n' > "$scratch/package/DEBIAN/postinst"
chmod +x "$scratch/package/DEBIAN/postinst"
dpkg-deb --root-owner-group --build "$scratch/package" "$scratch/fixture.deb" >/dev/null
if guard "$good_action"; then exit 1; fi
[[ ! -e $scratch/validated ]]
grep -Fx 'archive guard: package declares a maintainer script or trigger' "$scratch/rejected"
rm -- "$scratch/package/DEBIAN/postinst"
printf 'Replaces: mntfree-existing\n' >> "$scratch/package/DEBIAN/control"
dpkg-deb --root-owner-group --build "$scratch/package" "$scratch/fixture.deb" >/dev/null
if guard "$good_action"; then exit 1; fi
grep -Fx 'archive guard: package declares Replaces' "$scratch/rejected"
[[ ! -e $scratch/validated ]]
printf 'OK APT guard rejected a package that could implicitly replace an existing package\n'

sed -i '/^Replaces:/d' "$scratch/package/DEBIAN/control"
mkdir -p "$scratch/package/usr/share/mntfree-fixture" "$scratch/root/usr/share/mntfree-fixture"
printf 'new payload\n' > "$scratch/package/usr/share/mntfree-fixture/item"
dpkg-deb --root-owner-group --build "$scratch/package" "$scratch/fixture.deb" >/dev/null
archive_guard=(python3 "$scratch/check-archives.py" "$scratch/root" "$scratch/fixture.deb")
"${archive_guard[@]}"
printf 'existing local payload\n' > "$scratch/root/usr/share/mntfree-fixture/item"
if "${archive_guard[@]}" > "$scratch/archive-log" 2>&1; then exit 1; fi
grep -F 'would overwrite or traverse an existing path' "$scratch/archive-log"
[[ $(cat "$scratch/root/usr/share/mntfree-fixture/item") == 'existing local payload' ]]
rm -- "$scratch/root/usr/share/mntfree-fixture/item"
mkdir -p "$scratch/root/var/lib/dpkg"
: > "$scratch/root/var/lib/dpkg/status"
chmod 700 "$scratch/root/usr/share/mntfree-fixture"
dpkg --root="$scratch/root" --log="$scratch/dpkg.log" --force-not-root --install "$scratch/fixture.deb" >/dev/null
[[ $(cat "$scratch/root/usr/share/mntfree-fixture/item") == 'new payload' ]]
[[ $(stat -c %a "$scratch/root/usr/share/mntfree-fixture") == 700 ]]
before=$(sha256sum "$scratch/root/var/lib/dpkg/status")
printf 'OK guarded fixture installed through dpkg in an isolated root\n'
rm -- "$scratch/root/usr/share/mntfree-fixture/item"
if "${archive_guard[@]}" > "$scratch/archive-log" 2>&1; then exit 1; fi
grep -F 'touches an owned or reserved dpkg path' "$scratch/archive-log"
[[ $(sha256sum "$scratch/root/var/lib/dpkg/status") == "$before" ]]
printf 'OK archive guard preserved an existing local file and rejected an absent dpkg-owned file\n'
