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
[[ -s $scratch/guard ]]
mkdir -p "$scratch/package/DEBIAN"
printf 'Package: mntfree-test\nVersion: 1.0\nArchitecture: all\nMaintainer: Fixture <fixture@example.invalid>\nDescription: fixture\n' \
    > "$scratch/package/DEBIAN/control"
dpkg-deb --root-owner-group --build "$scratch/package" "$scratch/fixture.deb" >/dev/null
printf 'mntfree-test 1.0\n' > "$scratch/approved"
: > "$scratch/maintainers"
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
grep -F 'mntfree-test=1.0 declares a maintainer script or trigger' "$scratch/rejected"
printf 'mntfree-test 1.0\n' > "$scratch/maintainers"
guard "$good_action"
[[ -f $scratch/validated ]]
printf 'OK maintainer hook requires an exception for the exact package version\n'
