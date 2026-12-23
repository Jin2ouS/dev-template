#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

# Use an independent namespace for the test fixtures even when running in CI.
export GITHUB_REPOSITORY=${GITHUB_REPOSITORY:-local/dev-template}
export GITHUB_RUN_ID=${GITHUB_RUN_ID:-$$}
export GITHUB_RUN_ATTEMPT=${GITHUB_RUN_ATTEMPT:-1}
export GITHUB_JOB=runner_contract_test
cleanup=(bash scripts/runner-cleanup.sh)
preflight=(bash scripts/runner-preflight.sh)
setup=(bash scripts/runner-setup.sh)
scopes=()
finish() {
    local scope
    for scope in "${scopes[@]}"; do "${cleanup[@]}" cleanup "$scope" --apply || true; done
}
trap finish EXIT

for script in scripts/runner-{preflight,setup,cleanup}.sh; do bash -n "$script"; done
"${preflight[@]}" verify --tool git --package coreutils
if "${preflight[@]}" verify --tool no-mntfree-test-executable; then exit 1; fi
if "${preflight[@]}" verify --probe-auth; then exit 1; fi

# shellcheck disable=SC1091
. /etc/os-release
"${setup[@]}" --expect-os "$ID:$VERSION_ID" --package bash --package bash
if "${setup[@]}" --expect-os "$ID:$VERSION_ID" --package no-mntfree-test-package; then exit 1; fi
if "${setup[@]}" --expect-os "$ID:invalid" --package bash; then exit 1; fi

scope=$("${cleanup[@]}" init)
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
first=$("${cleanup[@]}" init --docker)
scopes+=("$first")
second=$("${cleanup[@]}" init --docker)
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
wait "$first_pid"
wait "$second_pid"
first_address=$(start_compose "$first" "$first_project" port owned 8080)
second_address=$(start_compose "$second" "$second_project" port owned 8080)
[[ $first_address == 127.0.0.1:* && $second_address == 127.0.0.1:* &&
   $first_address != "$second_address" && $first_project != "$second_project" ]]
printf 'OK parallel scopes %s and %s\n' "$first_address" "$second_address"
retained=$(start_compose "$first" "$first_project" ps -q retained)
[[ $retained =~ ^[0-9a-f]{64}$ ]]
trap 'docker container rm -f "$retained" >/dev/null 2>&1 || true; finish' EXIT

"${cleanup[@]}" cleanup "$first"
[[ -n $(start_compose "$first" "$first_project" ps -q owned) ]]
if "${cleanup[@]}" cleanup "$first" --apply; then exit 1; fi
[[ -d $first && -z $(start_compose "$first" "$first_project" ps -q owned) ]]
docker container inspect "$retained" >/dev/null
docker volume inspect "${first_project}_data" >/dev/null
[[ $(start_compose "$second" "$second_project" port owned 8080) == "$second_address" ]]
printf 'OK partial cleanup preserved unlabeled and parallel resources\n'
docker container rm -f "$retained" >/dev/null
"${cleanup[@]}" cleanup "$first" --apply
"${cleanup[@]}" cleanup "$first" --apply
"${cleanup[@]}" cleanup "$second" --apply

"${preflight[@]}" verify --smoke "$image"
