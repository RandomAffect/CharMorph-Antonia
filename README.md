# Antonia for CharMorph

The release workflow builds `antonia.zip` from the CharMorph-db commit in `DATABASE_REVISION`. The model, metarig, joint data, weights, and shared Rigify tweaks all come from that commit.

To publish a new Antonia release, update `DATABASE_REVISION` and push a tag of the form `antonia-<first 12 characters of the database commit>` on the commit with that workflow. The workflow publishes the ZIP under this repository's releases.
