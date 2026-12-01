This Blender 5.2 LTS development release provides a dedicated, versioned Antonia Polygon download for CharMorph.

## Install Antonia

- **Online.** With the CharMorph add-on installed, open its preferences, choose **Online**, and select **Download** beside Antonia.
- **From disk.** Download `antonia-blender-5.2.lts-dev.0.zip` under **Assets**. In CharMorph’s preferences, choose **Local Folder**, select the folder containing the ZIP, and select **Install** beside Antonia.

## Model changes

- Antonia’s Rigify configuration points to the `metarig-antonia` object. The download includes the metarig, joint data, weights, and shared rig tweaks. Generating the rig requires Rigify.
- Antonia uses the eyelashes embedded in the model.

## Release packaging

The ZIP packages Antonia from the pinned CharMorph-db revision `4d68ed9579ba` and records the full source commit in the ZIP comment. It keeps the shared Rigify tweaks inside the `antonia/` directory so the model can be installed on its own. The builder rejects case-insensitive path collisions and unresolved Git LFS pointers and checks the archive’s integrity before replacing the output.

The workflow names the ZIP after the Git tag and marks new numbered development releases as latest. Newly created GitHub releases include the ZIP’s SHA-256 checksum. On reruns, the workflow compares any existing attachment byte for byte with the rebuilt ZIP.
