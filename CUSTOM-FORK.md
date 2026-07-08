# Custom AeroSpace fork — maintenance guide

This is a downstream fork of [nikitabobko/AeroSpace](https://github.com/nikitabobko/AeroSpace)
with a few local behavior patches. This doc explains how it's structured and how to migrate
the patches onto a new upstream release.

## Structure

- **`upstream` remote** → `nikitabobko/AeroSpace` (the original).
- **`origin` remote** → `andriivelhov/AeroSpace` (this fork).
- **`custom` branch** → our patches as clean commits, based directly on an upstream **version tag**
  (currently `v0.21.2-Beta`). It is intentionally a *short stack of commits on top of a tag*, not
  a merge of `main`, so it rebases cleanly onto future tags.

Our commits (see `git log v0.21.2-Beta..custom`):
1. **Focus: restore-to-opener on close, keep emptied workspace (#1097)** — the focus-race fixes.
2. **Layout: center windows when manually floated** — floating-window centering.

Each commit compiles on its own.

## What the patches do

- Closing a window returns focus to the window you opened it from (floating or tiled) — fixes the
  close-time focus race, upstream issue #1097.
- Closing the last window on a workspace keeps you on that (now-empty) workspace.
- Quitting the focused app keeps you on the emptied workspace (experimental ~1s guard).
- Minimizing the focused window keeps you on the current workspace instead of jumping to another
  workspace that has an open window.
- Manually floating a tiled window centers it with a sensible size; windows that float *by default*
  (on-window-detected rules) keep their own frame.

(The `--ignore-floating` directional-focus tweak lives in `~/.config/karabiner/karabiner.json`,
not in this fork.)

## Migrate the patches to a new upstream version

When a new AeroSpace release (e.g. `v0.22.0-Beta`) comes out:

```bash
cd ~/Developer/AeroSpace
git fetch upstream --tags

# 1. See what changed upstream since our base (helps anticipate conflicts)
git log --oneline v0.21.1-Beta..v0.22.0-Beta
#    ...and specifically in the files we patch:
git diff v0.21.1-Beta..v0.22.0-Beta -- \
  Sources/AppBundle/focus.swift Sources/AppBundle/focusCache.swift \
  Sources/AppBundle/layout/refresh.swift Sources/AppBundle/tree/MacWindow.swift \
  Sources/AppBundle/initAppBundle.swift Sources/AppBundle/command/impl/LayoutCommand.swift

# 2. Replay our commits onto the new tag
git checkout custom
git rebase --onto v0.22.0-Beta v0.21.1-Beta custom
#    Resolve any conflicts git reports (it points at the exact hunks), then:
#    git add <file> && git rebase --continue

# 3. Move our branch base label forward for next time (optional but tidy):
#    after a successful rebase, `custom` now sits on v0.22.0-Beta.

# 4. Rebuild, sign, install (see "Build & install" below), then push:
git push --force-with-lease origin custom
```

Git does the "what's different" automatically and only stops on hunks that actually conflict
(i.e. where upstream changed code we also touched). Those need a human/LLM to resolve — see the
"Porting notes" in `~/.config/aerospace/patches/README.md` for the kinds of API changes to expect
(e.g. 0.20.3→0.21.1 changed `getAxRect` to take a `CancellationMode`, made commands non-throwing,
and moved floating windows into a `.floatingWindowsContainer`).

## Build & install

Requires the Swift/Xcode toolchain and **Homebrew bash ≥ 5** (`brew install bash`).

```bash
cd ~/Developer/AeroSpace
export PATH="/opt/homebrew/bin:$PATH"           # so the build finds bash 5
./generate.sh --ignore-xcodeproj --ignore-cmd-help
swift build -c release --arch arm64 --product AeroSpaceApp

# Swap the patched executable into the stock same-version .app and sign with the STABLE cert
killall AeroSpace
cp .build/release/AeroSpaceApp /Applications/AeroSpace.app/Contents/MacOS/AeroSpace
rm -rf /Applications/AeroSpace.app/Contents/_CodeSignature
codesign --force --sign aerospace-selfsign --timestamp=none /Applications/AeroSpace.app
xattr -cr /Applications/AeroSpace.app
open /Applications/AeroSpace.app
```

**Signing:** we sign with a stable self-signed cert `aerospace-selfsign` (login keychain) so the
macOS Accessibility grant persists across rebuilds. If the cert is missing, recreate it — see
`~/.config/aerospace/patches/README.md`.

> Tip: refresh `~/.config/aerospace/patches/focus-restore-floating-1097.patch` after a successful
> migration with `git diff v<new-tag>..custom -- Sources/ > ~/.config/aerospace/patches/focus-restore-floating-1097.patch`
> so the standalone patch file stays in sync with the fork.

## Revert to stock

```bash
brew reinstall --cask aerospace && open /Applications/AeroSpace.app
```
