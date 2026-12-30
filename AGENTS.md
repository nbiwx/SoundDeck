# Sound Deck fork • Agent rules V1.0

Use Simplified Chinese for owner updates. Follow [CLAUDE.md](CLAUDE.md) for technical English in documentation, comments and commit messages. Read the [README](README.md) and the instructions on the target branch. Ask about unclear acceptance criteria. Continue independent work.

## Protect the Chinese build

- Keep `zh-cn` as a long-lived branch. This file describes the fork policy on `main`. Earlier branches can have different instructions. Read the fork policy before work on a Chinese update.
- Check the base commit and the changes to playback and persistence. Preserve those fixes when you update labels. Compare the actual Swift sources. Do not assume that all changes are text changes.
- Use a separate work branch for upstream updates. Keep the last tested commit and package. Do not overwrite `zh-cn` or submit it as a disposable pull request branch. Get approval after device tests before replacing a stable build.
- Use the Xcode project for builds. Check the active target and its version settings. The root `Info.plist` can be obsolete. Preserve the app ID, signing method, library paths and access to imported sounds.
- Use the test library. Never reset the user's sound library. Test launch, import, playback, saved pads, hotkeys and Chinese labels after a restart. Test data migration on a copy. Back up data and verify recovery before a risky change.

Run the applicable checks on a Mac. Record any checks that the current branch or machine cannot run.

```sh
xcodebuild -project SoundDeck.xcodeproj -scheme SoundDeck -configuration Debug build
xcodebuild -project SoundDeck.xcodeproj -scheme SoundDeck -destination 'platform=macOS' -only-testing:SoundDeckTests test
```

## Work and delivery

- Check the branch, staged changes, `git status` and the latest commits. Use `git fetch` on the correct remote before you compare histories. Identify the writable fork and the upstream repository. Report offline checks. Use one local clone per machine and a separate worktree for each concurrent task.
- Preserve other changes. Stage only the intended paths or hunks. Review `git diff --cached`. Never stage the full tree with `git add .`. Use a short commit message with a `feat:`, `fix:`, `docs:` or `chore:` prefix.
- For each substantial change, increment the applicable fork version once, update the change log and make a local Git commit. Keep the upstream base version identifiable. Use `docs/CHANGELOG.md` if no log exists. Preserve the app version for documentation changes. Confirm incompatible changes with the owner.
- Keep the README short. Put detailed notes in `docs/`. Keep temporary files, credentials, recordings, signing files and build products out of Git.
- For a handoff, record the branch, base, code commit, target version, owner, checks and next step. Use one task record under `docs/handoffs/` when necessary. Verify the commit on the next machine. A local commit is only on that machine until transfer. Do not increment the version again during a handoff.
- Get explicit approval for a push, merge, tag, release or installation. Get specific approval for deletion, a force push or a visibility change. Verify remote commits after a push.
- Keep development and test builds separate from stable builds. Require device tests and owner approval for stable status. Keep the source commit, tested package, checksum and test results in a separate backup.
- Report changes, version, branch, commit, tests, untested behavior, risks, remote status and next steps in Chinese.
