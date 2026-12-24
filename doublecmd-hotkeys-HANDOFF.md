# doublecmd default hotkeys — HANDOFF

Updated: 2026-12-24

## Goal

Make the fork's preferred key bindings ship as defaults, so anyone pulling
`banana/master` gets them on first start, and existing profiles are migrated.

## Stage

F8 work: done, verified, pushed. F7, F8 and Shift+F8 all run `cm_MakeDir`; the bottom
function-key bar's F8 button is MkDir too. Delete is Del / Shift+Del only.

Shift+E → `cm_SortByDate` and Ctrl+U → `cm_Copy` (hkVersion 81): fixed, built
(release, qt5) and verified on GoldenSalt 2026-12-24; committed to master. Both were
in the code before but never registered (see Gotchas).

F4 → `cm_CopyFullNamesToClip` (hkVersion 82): built and bindings verified same
day; committed to master. F4 keypress and clipboard result not tested.

## Changed

- `src/uglobs.pas:176` — `hkVersion` 78 → 82 with changelog comments (79-82).
- `src/uglobs.pas` `LoadDefaultHotkeyBindings` — `< 82` migration drops stock
  F4 → `cm_Edit`; F4 added to `cm_CopyFullNamesToClip`. `src/fmain.lfm` `btnF4`
  runs it too, caption "Copy path".
- `src/uglobs.pas` — Ctrl+U and Shift+E use the `OldShortcuts`
  overload of `AddIfNotExists`.
- `src/uglobs.pas` `LoadDefaultHotkeyBindings` (~line 1190): `< 80` migration
  removes `F8`/`Shift+F8 → cm_Delete` and the interim v79 `F8 → cm_MakeDir`;
  `cm_MakeDir` added as F7/F8/Shift+F8 with `OldShortcuts=['F7']`.
- `src/fmain.lfm` `btnF8`: `Action = actMakeDir`, caption "Directory", no
  click/mousedown handlers. `src/fmain.pas`: `btnF8Click` and
  `btnF8MouseDown` (trash context menu on right-click) deleted.
- `doc/last_updated.md` — items 18-20.

## Decisions

- F4 copies the full path instead of editing (user's request, 2026-12-24).
  `cm_Edit` was left without a main-window key.
- Migration via hkVersion, not just a new default: `AddIfNotExists` never
  overrides an existing binding, and its `OldShortcuts` overload only adds
  when every existing entry for the command equals the old set. So the
  migration strips F8 from `cm_MakeDir` too before re-adding F7/F8/Shift+F8.
- Right-click trash context menu on the F8 bar button dropped with the
  button's delete role; still reachable elsewhere (trash can in drive bar).

## Open / Next

- Same pattern, untouched upstream macOS-only code: `Cmd+L` for `cm_GotoLine`
  (Viewer) and `cm_EditGotoLine` (Editor) come after a Cmd/Ctrl+G default and
  are probably dropped too. Not testable on Linux.
- Unsynced: Obsidian note on LINKINPARK,
  `C:\Users\User\Documents\PROGTODO\CC-Codex\Projects\doublecmd.md`. Add
  under "What has been done": "2026-12-24 Shift+E (sort by date) and Ctrl+U
  (copy) defaults now really register; F4 copies full path, hkVersion 82"; data location
  `GoldenSalt: /home/user/github/doublecmd`, config `~/.config/doublecmd`.

## Gotchas

- `AddIfNotExists([key],[],cmd)` does nothing if `cmd` already has ANY hotkey.
  For a second key use `AddIfNotExists([key2],cmd,[key1],[])` or list all keys
  in one call, and bump `hkVersion`, or existing profiles never get it.
- `EListError` flake without losing built plugins (`clean.sh` deletes them):
  `rm -f units/x86_64-linux-qt5/*.{ppu,o,compiled}` and rebuild (~20 s).
- `lazbuild` without `--bm=release` gives a 102 MB debug binary (release: 17 MB).
- Verify migrations without touching the live profile: copy
  `%APPDATA%\doublecmd\shortcuts.scf` into a temp dir and run
  `doublecmd.exe --no-splash --config-dir=<tmp> -L C:\ -R C:\`, close with
  `CloseMainWindow()`, then inspect the saved `shortcuts.scf` (Version attr).
- Every build this session hit the stale-PPU `EListError` flake on first try;
  `clean.bat` + `build.bat components` + lazbuild fixed it (~35 s). A running
  instance locks `doublecmd.exe.old`, so rename to a fresh name (`.old2`).
- `C:\cc\cc-docs\sync.ps1` aborts on git's CRLF warning (PowerShell treats
  stderr as an error) and leaves the file staged; commit/push in cc-docs by hand.
