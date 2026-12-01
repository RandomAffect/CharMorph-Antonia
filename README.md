# Antonia for CharMorph

## Antonia releases

[Release notes for `blender-5.2.lts-dev.0`](release-notes/antonia-blender-5.2.lts-dev.0.md)

The release workflow builds `antonia-<tag>.zip` from the CharMorph-db commit with the same tag as CharMorph-Antonia. The model, metarig, joint data, weights, and shared Rigify tweaks all come from that commit.

First push the tag to CharMorph-db on GitHub, then push the same tag on the CharMorph-Antonia commit with the release workflow. Use a numbered development tag such as `blender-5.2.lts-dev.0` or a SHA tag of the form `antonia-<first 12 characters of the database commit>`. Keep both tags fixed so reruns use the same source. The workflow attaches the ZIP to this repository's GitHub release using the full tag, for example `antonia-blender-5.2.lts-dev.0.zip`.

With `origin` pointing to the local mirror, use [the publish script](scripts/publish_antonia_release.sh) to push the Antonia tag through the mirror to GitHub. The GitHub push uses SSH and requires a key with push access to CharMorph-Antonia.

```sh
./scripts/publish_antonia_release.sh blender-5.2.lts-dev.0
```

With Python 3 installed and `gh` authenticated, run [the release notes script](scripts/update_antonia_release_notes.sh) with the same tag. It waits up to 20 minutes for the ZIP, reads `release-notes/antonia-<tag>.md` from the tagged commit, and includes the uploaded ZIP’s database revision and SHA-256 checksum in the release description.

```sh
./scripts/update_antonia_release_notes.sh blender-5.2.lts-dev.0
```
