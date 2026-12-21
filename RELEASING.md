# Releasing the launcher

1. Set `src/launcher-version` to an unused version higher than the latest release, such as `v0.9.40`, and merge the change into `master`.
2. In the upstream repo, go to **Actions → Draft launcher release → Run workflow**. Select `master` and enter the new version in the optional `expected_tag` field. The workflow reads the version from `src/launcher-version` and creates a draft for that commit with generated release notes.
3. Open the draft under **Releases**, review the notes, and publish it as the latest stable release. Confirm the new version appears on the [latest release page](https://github.com/The-Balthazar/LOVE-LOUD/releases/latest).

Publishing the release is sufficient for launcher code updates. Existing installations download GitHub’s generated source ZIP, verify that `src/launcher-version` matches the release tag, and apply the update on restart.

## Optional Windows package

Include a Windows package when you want to offer a ready-to-run download for first-time users or distribute an updated LÖVE runtime.

While the release is still a draft, run **Actions → Build** for the same commit used to create the draft. Download the `LOUD-LOVE` artifact ZIP, which contains `LOVE-LOUD.exe` and its DLLs, and attach it to the draft before publishing.
