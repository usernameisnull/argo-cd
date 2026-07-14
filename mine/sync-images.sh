#!/usr/bin/env bash

set -euo pipefail

SOURCE_MANIFEST="${SOURCE_MANIFEST:-manifests/install.yaml}"
OUTPUT_MANIFEST="${OUTPUT_MANIFEST:-mine/install.yaml}"
IMAGE_PREFIX="${IMAGE_PREFIX:-release-ci.daocloud.io/demo}"

if [[ ! -f "$SOURCE_MANIFEST" ]]; then
    echo "source manifest not found: $SOURCE_MANIFEST" >&2
    exit 1
fi

mkdir -p "$(dirname "$OUTPUT_MANIFEST")"
cp "$SOURCE_MANIFEST" "$OUTPUT_MANIFEST"

mapfile -t images < <(
    sed -nE 's/^[[:space:]]*image:[[:space:]]*([^[:space:]#]+).*/\1/p' "$SOURCE_MANIFEST" \
        | sort -u
)

if [[ ${#images[@]} -eq 0 ]]; then
    echo "no image references found in $SOURCE_MANIFEST" >&2
    exit 1
fi

# Replace only the registry in the manifest; preserve every source tag.
target_for() {
    local source="$1"
    printf '%s/%s\n' "$IMAGE_PREFIX" "${source#*/}"
}

# Argo CD images also receive a latest tag in the destination registry.
latest_target_for() {
    local source="$1"
    local source_path="${source#*/}"
    if [[ "$source_path" == argoproj/argocd:* && "$source_path" != argoproj/argocd:latest ]]; then
        printf '%s/argoproj/argocd:latest\n' "$IMAGE_PREFIX"
    fi
}

# Render the output manifest from IMAGE_PREFIX on every run.
for source in "${images[@]}"; do
    target="$(target_for "$source")"
    SOURCE="$source" TARGET="$target" perl -0pi -e \
        's/\Q$ENV{SOURCE}\E/$ENV{TARGET}/g' "$OUTPUT_MANIFEST"
done

echo "wrote $OUTPUT_MANIFEST"

if ! command -v regctl >/dev/null 2>&1; then
    echo "regctl is required to sync images but was not found in PATH" >&2
    exit 1
fi

for source in "${images[@]}"; do
    target="$(target_for "$source")"
    echo "copying linux/amd64: $source -> $target"
    regctl image copy --platform linux/amd64 "$source" "$target"

    latest_target="$(latest_target_for "$source")"
    if [[ -n "$latest_target" ]]; then
        echo "copying linux/amd64: $source -> $latest_target"
        regctl image copy --platform linux/amd64 "$source" "$latest_target"
    fi
done