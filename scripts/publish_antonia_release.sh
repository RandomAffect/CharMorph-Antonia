#!/usr/bin/env bash
# @file Trigger the Antonia release build through the local Git mirror.

set -euo pipefail

usage() {
    cat <<'EOF'
Usage: publish_antonia_release.sh [--] TAG
       publish_antonia_release.sh -h | --help

Push an existing Antonia release tag through the local origin mirror to GitHub.
The GitHub push uses SSH and starts the Release Antonia workflow for a new tag.
Publish the matching CharMorph-db tag on GitHub first.

Exit status: 0 on success, 1 on push or setup failure, 2 on invalid arguments.
EOF
}

fail() {
    printf '%s: %s\n' "${0##*/}" "$*" >&2
    exit 1
}

if [[ $# == 1 && ( $1 == -h || $1 == --help ) ]]; then
    usage
    exit 0
fi
if [[ ${1-} == -- ]]; then
    shift
fi
if [[ $# != 1 ]]; then
    usage >&2
    exit 2
fi

tag=$1
tag_ref="refs/tags/$tag"
dev_tag_pattern='^blender-5[.]2[.]lts-dev[.][0-9]+$'
sha_tag_pattern='^antonia-[0-9a-f]{12}$'
if ! git check-ref-format "$tag_ref" ||
    [[ ! $tag =~ $dev_tag_pattern && ! $tag =~ $sha_tag_pattern ]]; then
    printf 'Unsupported Antonia release tag %s\n' "$tag" >&2
    exit 2
fi

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
github_url=git@github.com:RandomAffect/CharMorph-Antonia.git

# Push the same tag object to the mirror and GitHub.
tag_object=$(git -C "$repo_dir" rev-parse --verify --quiet "$tag_ref") ||
    fail "Local tag $tag does not exist."
commit=$(git -C "$repo_dir" rev-parse --verify --quiet "${tag_object}^{commit}") ||
    fail "Tag $tag must point to a commit."
git -C "$repo_dir" cat-file blob "$commit:.github/workflows/release.yml" >/dev/null 2>&1 ||
    fail "Tag $tag must include the Release Antonia workflow."

mirror=$(git -C "$repo_dir" remote get-url --push origin) ||
    fail 'Configure origin to point to the local Git mirror.'
[[ $mirror != *://* ]] || fail 'The origin push URL must use a local filesystem path.'
if [[ $mirror != /* ]]; then
    mirror="$repo_dir/$mirror"
fi
# Git's local transport also accepts a configured path without the .git suffix.
mirror_dir=
for candidate in "$mirror" "${mirror%/}.git"; do
    [[ -d $candidate ]] || continue
    if git rev-parse --resolve-git-dir "$candidate/.git" >/dev/null 2>&1 ||
        git rev-parse --resolve-git-dir "$candidate" >/dev/null 2>&1; then
        mirror_dir=$candidate
        break
    fi
done
[[ -n $mirror_dir ]] ||
    fail "Could not find the local origin mirror. Checked $mirror and ${mirror%/}.git."

git -C "$repo_dir" push --no-follow-tags "$mirror_dir" "$tag_object:$tag_ref" ||
    fail "Could not push $tag to the local mirror."
git -C "$mirror_dir" push --no-follow-tags "$github_url" "$tag_object:$tag_ref" ||
    fail "Could not push $tag from the local mirror to GitHub."
