# Antonia for CharMorph

## Antonia releases

[Release notes for `blender-5.2.lts-dev.0`](release-notes/antonia-blender-5.2.lts-dev.0.md)

The release workflow builds `antonia-<tag>.zip` from the CharMorph-db commit in `DATABASE_REVISION`. The model, metarig, joint data, weights, and shared Rigify tweaks all come from that commit.

For a numbered development release such as `blender-5.2.lts-dev.0`, push the tag on the commit with the release workflow and intended database pin. For a SHA-tagged release, update `DATABASE_REVISION` and use a tag of the form `antonia-<first 12 characters of the database commit>`. The workflow attaches the ZIP to this repository's GitHub release using the full tag, for example `antonia-blender-5.2.lts-dev.0.zip`.
