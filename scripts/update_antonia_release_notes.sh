#!/usr/bin/env bash
# @file Update the GitHub release description from a tagged Antonia notes file.

set -euo pipefail

usage() {
    cat <<'EOF'
Usage: update_antonia_release_notes.sh [--] TAG
       update_antonia_release_notes.sh -h | --help

Wait up to 20 minutes for the published Antonia ZIP, then apply
release-notes/antonia-TAG.md from the local tag with the database revision
and checksum from the published ZIP. Requires Python 3 and an authenticated
GitHub CLI.

Exit status: 0 on success, 1 on update failure, 2 on invalid arguments.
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

command -v gh >/dev/null || fail 'Install the GitHub CLI (gh).'
command -v python3 >/dev/null || fail 'Install Python 3 (python3).'
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
github_repo=github.com/RandomAffect/CharMorph-Antonia
github_url="https://$github_repo"
asset="antonia-$tag.zip"

commit=$(git -C "$repo_dir" rev-parse --verify --quiet "${tag_ref}^{commit}") ||
    fail "Local tag $tag must exist and point to a commit."
notes_path="release-notes/antonia-$tag.md"
notes=$(git -C "$repo_dir" cat-file blob "$commit:$notes_path" 2>/dev/null) ||
    fail "Tag $tag must include $notes_path."

gh auth status --hostname github.com >/dev/null || fail 'Authenticate with gh auth login.'

printf 'Waiting for %s on GitHub.\n' "$asset" >&2
asset_digest='select(.isDraft | not) | .assets[] |
    select(.state == "uploaded" and .size > 0 and .name == "'"$asset"'") |
    (.digest // "") | if . == "" then "missing" else . end'
deadline=$((SECONDS + 1200))
while :; do
    if digest=$(gh release view "$tag" --repo "$github_repo" --json isDraft,assets --jq "$asset_digest" 2>&1); then
        if [[ -n $digest ]]; then
            [[ $digest =~ ^sha256:[0-9a-f]{64}$ ]] ||
                fail "GitHub did not report a valid SHA-256 digest for $asset."
            break
        fi
    elif [[ $digest != 'release not found' ]]; then
        fail "$digest"
    fi
    if ((SECONDS >= deadline)); then
        fail "Timed out waiting for $asset. Check $github_url/actions/workflows/release.yml."
    fi
    sleep 10
done

database_revision=$(gh release download "$tag" --repo "$github_repo" --pattern "$asset" --output - |
    python3 -c '
from hashlib import sha256
from io import BytesIO
import re
import sys
from zipfile import BadZipFile, ZipFile

data = sys.stdin.buffer.read()
if sha256(data).hexdigest() != sys.argv[1]:
    sys.exit("Downloaded ZIP does not match the GitHub SHA-256 digest.")
try:
    with ZipFile(BytesIO(data)) as archive:
        revision = re.fullmatch(rb"CharMorph-db ([0-9a-f]{40})\n", archive.comment)
except BadZipFile as error:
    sys.exit(str(error))
if revision is None:
    sys.exit("ZIP comment is missing the CharMorph-db commit.")
print(revision[1].decode("ascii"))
' "${digest#sha256:}") || fail "Could not verify the database revision in $asset."

printf '%s\n\nBuilt from CharMorph-db commit `%s`. The SHA-256 of `%s` is `%s`.\n' \
    "$notes" "$database_revision" "$asset" "${digest#sha256:}" |
    gh release edit "$tag" --repo "$github_repo" --notes-file - ||
    fail "Could not apply the release notes for $tag."
