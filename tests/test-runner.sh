#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

# Use an independent namespace for the test fixtures even when running in CI.
export GITHUB_REPOSITORY=${GITHUB_REPOSITORY:-local/dev-template}
export GITHUB_RUN_ID=${GITHUB_RUN_ID:-$$}
export GITHUB_RUN_ATTEMPT=${GITHUB_RUN_ATTEMPT:-1}
export GITHUB_JOB=${GITHUB_JOB:-runner_contract_test}
cleanup=(bash scripts/runner-cleanup.sh)
preflight=(bash scripts/runner-preflight.sh)
setup=(bash scripts/runner-setup.sh)
scopes=()
fixture_label=io.mntfree.runner.ci-fixture
cleanup_fixture() {
    local scope=$1 project=${1##*/} ids id
    [[ -d $scope ]] || return 0
    "${cleanup[@]}" cleanup "$scope" >/dev/null || {
        # Owned networks and volumes can still be in use during a dry run,
        # but a missing daemon or invalid scope must block fixture removal.
        return 1
    }
    if [[ $(tail -n 1 -- "$scope/.runner-owner") != none ]]; then
        ids=$(docker container ls -aq --no-trunc --filter "label=$fixture_label=$project" \
            --filter "label=com.docker.compose.project=$project") || return 1
        while IFS= read -r id; do
            [[ -n $id ]] || continue
            [[ $id =~ ^[0-9a-f]{64}$ ]] || return 1
            docker container rm -f -- "$id" >/dev/null || return 1
        done <<< "$ids"
    fi
    "${cleanup[@]}" cleanup "$scope" --apply
}
finish() {
    local scope
    local result=0
    if [[ ${first_pid:-} ]]; then wait "$first_pid" 2>/dev/null || true; fi
    if [[ ${second_pid:-} ]]; then wait "$second_pid" 2>/dev/null || true; fi
    for scope in "${scopes[@]}"; do cleanup_fixture "$scope" || result=1; done
    return "$result"
}
if [[ ${1:-} == --cleanup-fixtures ]]; then
    if [[ -f ${MNTFREE_SCOPE_JOURNAL:-} ]]; then
        mapfile -t scopes < "$MNTFREE_SCOPE_JOURNAL"
        finish
    fi
    exit
fi
trap 'result=$?; finish || result=1; exit "$result"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

allocate_scope() {
    local scope
    scope=$("${cleanup[@]}" init "$@") || return 1
    if [[ ${MNTFREE_SCOPE_JOURNAL:-} ]] && ! printf '%s\n' "$scope" >> "$MNTFREE_SCOPE_JOURNAL"; then
        "${cleanup[@]}" cleanup "$scope" --apply
        return 1
    fi
    printf '%s\n' "$scope"
}

for script in scripts/runner-{preflight,setup,cleanup}.sh; do bash -n "$script"; done
"${preflight[@]}" verify --tool git --package coreutils
if "${preflight[@]}" verify --tool no-mntfree-test-executable; then exit 1; fi
if "${preflight[@]}" verify --probe-auth; then exit 1; fi

# shellcheck disable=SC1091
. /etc/os-release
"${setup[@]}" --expect-os "$ID:$VERSION_ID" --package bash --package bash
if "${setup[@]}" --expect-os "$ID:$VERSION_ID" --package no-mntfree-test-package; then exit 1; fi
if "${setup[@]}" --expect-os "$ID:invalid" --package bash; then exit 1; fi

scope=$(allocate_scope)
scopes+=("$scope")
printf test > "$scope/fixture"
if GITHUB_JOB=another_job "${cleanup[@]}" cleanup "$scope" --apply; then exit 1; fi
if GITHUB_RUN_ATTEMPT=9999 "${cleanup[@]}" cleanup "$scope" --apply; then exit 1; fi
if "${cleanup[@]}" cleanup "$scope/../${scope##*/}" --apply; then exit 1; fi
link="${scope%????????????}000000000000"
ln -s -- "$scope" "$link"
if "${cleanup[@]}" cleanup "$link" --apply; then exit 1; fi
unlink -- "$link"
"${cleanup[@]}" cleanup "$scope"
[[ -f $scope/fixture ]]
"${cleanup[@]}" cleanup "$scope" --apply
"${cleanup[@]}" cleanup "$scope" --apply

if [[ $# == 0 ]]; then exit; fi
[[ $# == 1 ]] || exit 2
image=$1
first=$(allocate_scope --docker)
scopes+=("$first")
second=$(allocate_scope --docker)
scopes+=("$second")
start_compose() {
    local directory=$1 project=$2
    shift 2
    docker compose --env-file /dev/null --project-directory "$directory" --project-name "$project" \
        -f "$directory/compose.yaml" "$@"
}
for directory in "$first" "$second"; do
    project=${directory##*/}
    cat > "$directory/compose.yaml" <<COMPOSE
services:
  owned:
    image: $image
    command: ['sleep', '300']
    ports: ['127.0.0.1::8080']
    volumes: ['data:/data']
    labels:
      io.mntfree.runner.scope: $project
  retained:
    image: $image
    command: ['sleep', '300']
    volumes: ['data:/data']
    labels:
      $fixture_label: $project
volumes:
  data:
    labels:
      io.mntfree.runner.scope: $project
networks:
  default:
    labels:
      io.mntfree.runner.scope: $project
COMPOSE
done
first_project=${first##*/}
second_project=${second##*/}
start_compose "$first" "$first_project" up -d --pull never owned retained &
first_pid=$!
start_compose "$second" "$second_project" up -d --pull never owned &
second_pid=$!
startup_failed=0
wait "$first_pid" || startup_failed=1
wait "$second_pid" || startup_failed=1
[[ $startup_failed == 0 ]]
first_address=$(start_compose "$first" "$first_project" port owned 8080)
second_address=$(start_compose "$second" "$second_project" port owned 8080)
[[ $first_address == 127.0.0.1:* && $second_address == 127.0.0.1:* &&
   $first_address != "$second_address" && $first_project != "$second_project" ]]
printf 'OK parallel scopes %s and %s\n' "$first_address" "$second_address"
retained=$(start_compose "$first" "$first_project" ps -q retained)
[[ $retained =~ ^[0-9a-f]{64}$ ]]
"${cleanup[@]}" cleanup "$first"
[[ -n $(start_compose "$first" "$first_project" ps -q owned) ]]
if "${cleanup[@]}" cleanup "$first" --apply; then exit 1; fi
[[ -d $first && -z $(start_compose "$first" "$first_project" ps -q owned) ]]
docker container inspect "$retained" >/dev/null
docker volume inspect "${first_project}_data" >/dev/null
[[ $(start_compose "$second" "$second_project" port owned 8080) == "$second_address" ]]
printf 'OK partial cleanup preserved unlabeled and parallel resources\n'
cleanup_fixture "$first"
"${cleanup[@]}" cleanup "$first" --apply
"${cleanup[@]}" cleanup "$second" --apply

"${preflight[@]}" verify --smoke "$image"
