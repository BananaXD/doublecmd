# Last Updated — 2026-10-12

Status log of the Directory Opus-inspired changes. Design doc: `doc/dopus-inspired-usability.md`.

## Done (implemented, compiled OK with `lazbuild --ws=qt5 src/doublecmd.lpi`)

1. **Multi-mode find-as-you-type bar** — `src/frames/fquicksearch.pas`
   - First typed character picks the mode, bold label on the left shows it:
     - no prefix → normal quick search (unchanged)
     - `*` → live filter mode (prefix stripped from the pattern, deleting `*` switches back).
       FIXED 2026-07-25: typing `*` never *opened* the bar — `CheckSearchOrFilter(UTF8Key)`
       discarded `+`/`-`/`*` chars (numpad-selection-key guard), so the mode was unreachable
       from the panel. Now only blocks `*` when the physical Num* key is down
       (`GetKeyState(VK_MULTIPLY)`, LCLIntf), keeping Num* = `cm_MarkInvert` intact while
       main-keyboard `*` (e.g. Shift+8) opens filter mode.
     - `>` → command palette: dropdown listbox above the bar over all `cm_` commands
       (name-prefix matches ranked first, then name/caption substring matches);
       Up/Down navigate, Enter/double-click execute
     - `/` or `~` → go-to-path mode, Enter navigates the active panel
       (goes through `ChooseFileSource`, so archives/URIs work)
   - New event `OnGoToPath`, wired in `src/fileviews/uorderedfileview.pas` (env vars expanded).

2. **Path aliases** — `gPathAliases` in `src/uglobs.pas`, persisted in `doublecmd.xml`
   under `PathAliases/Alias` nodes (Name/Path attributes).
   - `/name` ⏎ jumps to alias target, `/name/sub` appends the rest
   - `/name=/some/path` ⏎ defines an alias, `/name=` ⏎ sets it to the active
     panel's current dir (changed 2026-07-08, was delete), `/name=-` ⏎ deletes it
   - `/=` ⏎ (2026-07-12) saves the current dir as an alias named after its last
     path segment; `/=/some/path` likewise derives the name from the given path
   - Unknown alias = treated as a literal path, so `/home` still works.

3. **Batch inline rename** — `src/fileviews/ufileviewwithmainctrl.pas`
   - If F2 rename starts with 2+ files selected (`FRenBatch`), Enter commits and reopens
     the editor on the next selected file; Esc stops; mouse-click confirm ends the batch.
   - Refactored `edtRenameOnKeySwitch` into `RenameContinueAt` + `NextSelectedFileIndex`.
   - (F2 cycling name/full/ext and Up/Down rename-and-move already existed upstream.)

4. **Shift+E → `cm_SortByDate`** — default hotkey in `src/uglobs.pas` (~line 1214, next to
   the Ctrl+F5 default). Note: shadows starting a quick search with uppercase `E`.

5. New resourcestrings `rsQuickSearchModeCommand` / `rsQuickSearchModeGoTo` in `src/ulng.pas`.

6. **Ctrl+Shift+Alt+A → "name an alias for the current dir" popup** (done 2026-07-03)
   `cm_AddPathAlias` in `src/umaincommands.pas`: `ShowInputQuery` popup pre-filled with the
   last path segment, saves `gPathAliases.Values[name] := path`; filesystem-source only
   (warns otherwise); a typed leading `/` is stripped. Matching `actAddPathAlias` action in
   `src/fmain.pas` + `src/fmain.lfm` (`Tag = 14`, Category `Navigation` — the Tag is
   REQUIRED, the hotkey options page dereferences `Action.Tag`). Default hotkey
   `Ctrl+Shift+Alt+A` in uglobs.pas; also reachable via `>AddPathAlias` in the palette.

7. **Right-click "Open in terminal"** (done 2026-07-03) — `src/platform/unix/ushellcontextmenu.pas`
   New `OpenInTerminalSelect` handler using `ProcessExtCommandFork(gRunTermCmd,
   gRunTermParams, path)` (same as `cm_RunTerm`). Shown for directory items (opens that
   folder, before "Pack here...") and on the panel-background menu after "Refresh" (opens
   the current dir). Filesystem source only. Strings `rsMnuOpenInTerminal`,
   `rsMsgTitleAddPathAlias`, `rsMsgPromptAddPathAlias` added to uLng.

8. **Explicit hotkeys beat find-as-you-type** (2026-07-03) — `src/uhotkeymanager.pas`
   `KeyDownHandler` used to suppress ALL letter-key hotkeys whose modifier combo maps to a
   key-typing action (Shift is a "text" modifier, so plain/Shift letters = quick search and
   Ctrl+Alt[+Shift] letters = quick filter — this silently killed both Shift+E and
   Ctrl+Shift+Alt+A). Added `HasExplicitHotkey`: if the pressed shortcut is actually bound
   (control- or form-level), the hotkey fires instead of typing into the search bar.
   Trade-off: a bound letter combo can no longer start find-as-you-type with that letter.

9. **Go-to mode autofill** (2026-07-03) — `src/frames/fquicksearch.pas`
   Typing `/` now shows the alias list in the same dropdown used by `>` command mode
   (`/name  -  target` rows, prefix matches first). Up/Down/click select, Enter navigates.
   Precedence on Enter: an arrow/mouse-picked entry always wins; otherwise exact alias or
   existing literal path beats the top suggestion. List hides once a subpath (`/name/...`)
   or an `=` definition is being typed. Shared plumbing: `FDropdownValues` holds the value
   behind each visible row (command name / target path), `ShowDropdown` does sizing.
   - EXTENDED 2026-07-29: **subdirectory completion** (`UpdateDirectoryList`). Once the
     typed text goes past the first `/segment` — or is a `~/`, `C:`/`C:\`, or `\` drive
     form — the dropdown lists real subdirectories of the base directory (text up to the
     last separator, alias-expanded via `ResolveGoToPath`; on Windows a bare leading
     separator is resolved against the active panel's drive, mirroring
     `quickSearchGoToPath`). Rows show the full target path; name-prefix matches ranked
     first, then substring matches; enumeration via `uFindEx`/`FPS_ISDIR`. Enter
     precedence in `DoGoToPath` changed from `(Path = S) and not mbDirectoryExists(S)`
     to `not mbDirectoryExists(Path)` — otherwise an alias+partial like `/cc/dou`
     resolved to a nonexistent path and the highlighted suggestion was ignored.

10. **Windows parity** (2026-07-03, NOT compile-tested — no cross-compiler on this machine;
    verify on a Windows build):
    - "Open in terminal" added to `src/platform/win/ushellcontextmenu.pas`: background menu
      entry (after Refresh) runs `cm_RunTerm`; directory items get an entry executing
      `gRunTermCmd`/`gRunTermParams` with the clicked folder as start path via the existing
      `TExtActionCommand`/`USER_CMD_ID` mechanism.
    - Go-to mode on Windows (`{$IFDEF MSWINDOWS}` in fquicksearch.pas + uorderedfileview.pas):
      `\path` and no-alias `/path` resolve against the active panel's drive (fallback `C:`),
      UNC `\\server` left alone; `C:`/`C:\path` (any drive letter + colon) enters go-to mode
      and navigates literally; `/alias\sub` splits on both separators (`PATH_SEPARATORS`).

11. **Ctrl+U → copy to other panel** (2026-07-10) — default hotkey in `src/uglobs.pas`,
    "Main" context: `Ctrl+U` now runs `cm_Copy` (was `cm_Exchange`, which is now unbound).
    hkVersion bumped to 73 with a migration that rebinds existing profiles.

12. **Ctrl+Left / Ctrl+Right nudge the panel splitter** (2026-07-10)
    - `cm_PanelsSplitterPerPos` (`src/umaincommands.pas`) now accepts a signed
      `splitpct` (`+5`/`-5`) meaning relative to the current position, clamped 0–100;
      unsigned values stay absolute.
    - Default hotkeys in "Files Panel" context: `Ctrl+Left` = `splitpct=-5`,
      `Ctrl+Right` = `splitpct=+5` (were `cm_TransferLeft`/`cm_TransferRight`,
      now unbound; hkVersion 73 migration rebinds existing profiles).

13. **Ctrl+PgUp / Ctrl+PgDn switch tabs, Chrome-style** (2026-07-12) — "Main" context
    defaults in `src/uglobs.pas` now bind them to `cm_PrevTab`/`cm_NextTab` alongside
    Ctrl+Shift+Tab/Ctrl+Tab (single AddIfNotExists call per command with the existing
    shortcut passed as OldShortcuts, else the add is skipped — see item 12's fix).
    Previously `cm_ChangeDirToParent`/`cm_OpenArchive`, now unbound; hkVersion 75
    migration rebinds existing profiles.

14. **Flat view promotion, DOpus-style** (2026-07-26) — design-doc item 4.
    Core flat view already existed (`cm_FlatView`, Ctrl+B); this makes it first-class:
    - Default hotkeys (hkVersion 77): **Ctrl+B = `cm_FlatView dirs=off`**
      (files-only flat) and **Ctrl+Alt+F = `cm_FlatView dirs=on`** (flat with
      directory rows, DOpus "Mixed"). Each key enters/switches to its mode and
      exits flat view when pressed again in that same mode; migration removes
      old parameterless bindings first (AddIfNotExists skips existing shortcuts,
      item-12 lesson). To make Ctrl+Alt+F fire at all, the Windows AltGr
      suppression in `uhotkeymanager.pas` `KeyDownHandler` now consults
      `HasExplicitHotkey` (explicitly bound Ctrl+Alt combos beat typing).
    - **`cm_FlatView dirs=on|off|toggle`** — parameterized mode selection. New
      `FlatViewDirs` plumbed `TFileView` → `TFileListBuilder`
      → `TFileSourceListOperation`; only the filesystem list op honors it (WCX
      archives stay files-only). Enter/double-click on a dir row exits flat view
      and lands in that dir (`ChangePathToChild` flat branch uses `aFile.FullPath`;
      `SetCurrentPath` clears the flag). Parameterless `cm_FlatView` (menu item)
      keeps the old behavior: enter files-only flat / exit from any flat mode.
    - **`TFileView.ExitFlatView`** — extracted exit logic (navigate to active
      file's real dir, or pop the search-result source for `cm_FlatViewSel`);
      used by `cm_FlatView`, `cm_FlatViewSel`, and a new **Esc exits flat view**
      branch in `uorderedfileview.pas` (progressive: search bar → filter →
      cancel work → exit flat).
    - **Auto "Location" column** (columns view only): entering flat view installs
      a temporary slave columns class (`isSlave`/`ActiveColmSlave`, same mechanism
      as fFindDlg feed-to-panel) — a clone of the active set plus a synthetic
      `Location` column at index 1 with content `[DC().GETFILEPATH{}]` (so header
      sorting maps to `fsfPath`), rendered as the path *relative to the flat root*
      via an override in `MakeColumnsStrings`. Removed on exit; user's real column
      set never touched. `DoColumnResized` now skips width persistence for slave
      sets (also fixes latent width-corruption via fFindDlg slave tabs).
      New members `FFlatColumnsSet`/`FFlatLocationCol`/`EnsureFlatViewColumns`
      (called from `BeforeMakeFileList` + `DisplayFileListChanged`).
    - **FLAT badge**: `TPathLabel` got a `Prefix` property drawn inverted before
      the path (`TextIndent` keeps segment-click hit-testing aligned);
      `TFileViewHeader.UpdatePathLabel` sets it from `FlatView`;
      `TFileViewWithPanels.DisplayFileListChanged` refreshes the label.
      `actFlatView.Checked` tracked in `fmain.pas` (`UpdateFileView` +
      `FileViewFilesChanged`). Strings `rsColLocation`, `rsFlatViewIndicator`.
    - Not done (user deferred): live recursive FS watching on Windows,
      path-aware quick filter. Flat state is not session-persisted (upstream
      behavior, unchanged).

15. **"This PC" drives view, DOpus-style** (2026-07-30, Windows-only) — going up
    from a drive root and a `/thispc` alias. DC already shipped a full shell
    "Computer" file source (`TShellFileSource`, `src/filesources/shellfolder/`,
    Vista+, registered in `uosforms.pas`; lists drives with capacity, drive
    double-click returns to the filesystem via `fseorSymLink`); this wires it
    into navigation:
    - New helpers on `TShellFileSource` (`ushellfilesource.pas`):
      `HasComputerParent(fs, path)` — true for a plain-filesystem drive root
      (`X:\`, Vista+, not `fspNoneParent`); `DriveDisplayName(path)` — the
      drive's shell name inside This PC (e.g. "Local Disk (C:)") via
      `SHParseDisplayName` + `SHBindToParent` + `GetDisplayNameEx(SHGDN_INFOLDER)`
      — the *same* call `TShellListOperation.ListDrives` uses for `Name`, so
      cursor positioning matches exactly.
    - `TFileView.ChangePathToParent` (`ufileview.pas`): at a drive root with no
      higher file source, pushes a `TShellFileSource` at its root and
      `SetActiveFile(DriveDisplayName(...))` (async-safe via
      `RequestedActiveFile`). Backspace, `cm_ChangeDirToParent`, and `..` all
      funnel through here; Backspace at This PC root pops back via the existing
      `GoToPrevFileSourceHistory` branch.
    - `TFileListBuilder` (`ufileviewworker.pas`): the `..` row is now also added
      at drive roots (`HasComputerParent` OR-ed into the up-dir condition), so
      mouse users can click up from `C:\`.
    - `/thispc` built-in alias (`fquicksearch.pas`): `ResolveGoToPath` maps it to
      `\\\<RootName>\` (localized shell name, computed at runtime — never
      hard-coded "This PC"); subpaths `/thispc/...` are delimiter-normalized and
      appended; a user-defined `thispc` alias wins. Shown in the go-to dropdown
      (`UpdateAliasList`) after user aliases, suppressed if the user defined
      their own. Navigation needs no new code: `ChooseFileSource` already
      dispatches `\\\...` through `gVfsModuleList` → `IsSupportedPath`.
    - Grouping drives by SSD/HDD/network and free-space display (design phases
      3–4) not done yet; candidate follow-up in `ushelllistoperation.pas`
      (`SCID_FreeSpace`, seek-penalty IOCTL) — group *header rows* would need
      new columns-view machinery.
    - FIXED 2026-08-02: the listing took ~42 s *per problem drive* — of all
      the shell calls the listing makes, only `GetDetails(SCID_Capacity)`
      touches the network (measured per-property; enumeration, SFGAO
      attributes, INFOLDER/FORPARSING names are all served locally even for
      dead drives), and it blocks for the full SMB timeout. Two distinct
      failure modes, needing different handling in
      `TShellListOperation.ListDrives`:
      1. *Disconnected* mapped drive ("Unavailable" in `net use`): detected
         locally for free — `WNetGetConnectionW` ≠ `NO_ERROR` (MPR state
         table; new `MappedDriveConnected` helper) — capacity is skipped
         entirely, zero wait. Probing such a drive is what costs 42 s: it
         triggers the redirector's auto-reconnect. GOTCHAS that broke two fix
         attempts (verified with DCDebug timing + SendKeys-driven runs,
         `--debug-log=`): (a) these drives report `GetDriveType =
         DRIVE_NO_ROOT_PATH` (1), **not** `DRIVE_REMOTE` (const missing from
         the FPC Windows unit, declared locally); (b) the item's
         INFOLDER|FORPARSING name — `LinkTo` — is **"X:" with no backslash**
         (length 2), so a `Length = 3` drive-root test never matched and
         everything silently fell into the synchronous branch
         (85 s total). Append a backslash before `GetDriveTypeW`.
      2. *Connected-but-hung* drive (mapping says OK, host doesn't answer —
         e.g. a sleeping VPN peer): can't be detected without probing, so
         connected network drives are queried in parallel
         `TDriveCapacityThread`s (plain `uOSUtils.GetDiskFreeSpace`, no COM →
         no apartment issues) with a `CAPACITY_TIMEOUT` (1 s) deadline;
         timed-out drives get `SizeProperty.IsValid := False` and the
         abandoned thread self-frees via the `FDone`/`FRelease` handshake
         copied from `TNetworkThread`. Worst case the listing shows in ~1 s
         (Explorer avoids even that by filling sizes in asynchronously —
         would need per-item property update plumbing in DC's list-op model).
      A `GetConnectedRemoteNames` helper (WNetOpenEnum(RESOURCE_CONNECTED))
      also classifies UNC-form items, and local drives keep the synchronous
      shell query (measured 0 ms). Verified: 87.5 s → 2.2 s (with the 2 s
      deadline; 1 s now) with two dead + one hung drive present; icons and
      all other per-item shell calls (attributes, names) measured local/fast
      even for dead drives.
      `TShellFileSource.DriveDisplayName` was also rewritten to *enumerate*
      the Computer folder and match by FORPARSING name instead of
      `SHParseDisplayName(path)` — parsing a hung drive's path by name
      blocked 82 s (it probes), enumeration is local.
      Also of note: `\\name` (two backslashes) is *UNC*, handled by
      `TWinNetFileSource` — typing `\\thispc` browses for a network host
      named "thispc" and stalls; the alias forms are `/thispc` and `\thispc`.

16. **Startup freeze with dead network drives fixed** (2026-08-26, Windows-only
    helper, shared-code call sites) — the app froze invisibly for minutes at
    launch whenever the NAS was asleep. Root cause: restoring saved tabs
    (`FormCreate → LoadTabs → TFileView.LoadConfiguration`, ufileview.pas)
    calls `GetDeepestExistingPath` on each tab's saved path **synchronously on
    the main thread, before the main window is shown** — and that walks the
    path upward with one blocking `mbDirectoryExists` (`GetFileAttributesW`)
    per segment. On a dead host each probe blocks for the full SMB
    auto-reconnect timeout (~20–42 s), × path segments × 16 tabs. Diagnosed
    live with gdb stack sampling; reproduced deterministically by pointing the
    saved tabs at a blackhole IP (`--config-dir` on a copied config): window
    hidden+hung for 36 s, hang bursts to 67 s, with ONE dead host.
    - New `IsNetworkBackedPath(Path)` in `uOSUtils`: true for UNC paths and
      drive letters that are `DRIVE_REMOTE` or a (possibly disconnected)
      mapped drive per `WNetGetConnectionW` — answered from local MPR state
      only, never touches the network (same lesson as item 15: *any* probe of
      a dead path triggers the redirector's reconnect).
    - Gated all main-thread `GetDeepestExistingPath` walks with it: tab
      restore (`ufileview.pas` LoadConfiguration), legacy tab config + command
      line paths (`fmain.pas` LoadTabsXml/LoadTabsCommandLine), and the
      watcher's `fswSelfDeleted` fallback (`ufileview.pas`) which had the same
      freeze when a NAS died mid-session. Network paths are restored as
      saved; the asynchronous listing copes (observed: dead tab falls back to
      its last reachable history path, everything else lists normally).
    - Verified with the blackhole-IP config: window visible in 1.0 s, zero
      hung intervals over 75 s (was: first paint 36 s). No test seam exists
      for this (startup + real SMB timeouts), so the probe script pattern is
      the regression check: watch window visibility/`IsHungAppWindow` after
      launch with a poisoned `--config-dir`.
    - Still synchronous by design (fast, local-state only): the
      `TFileSystemFileSource.GetParentDir` deepest-path walk — navigating up
      *from* a dead network dir can still probe; candidate follow-up.

17. **Letter hotkeys no longer steal keystrokes from edit controls**
    (2026-08-27) — user hotkey `Shift+E → cm_SortByDate` fired during inline
    rename (F2), flipping the sort instead of typing a capital E. Same family
    as the quick-search fix in `THotKeyManager.KeyDownHandler`
    (uhotkeymanager.pas): the quick-search bar was special-cased as a "typing
    control", but the inline rename editor (and the command line) are not
    registered with the hotkey manager at all, so `HasExplicitHotkey` matched
    the form-level binding and claimed the key. Generalized: a focused
    `TCustomEdit`/`TCustomComboBox` descendant that is *not* registered with
    the hotkey manager is treated as a typing control — form-level bindings
    on typeable keys (letters/digits, incl. Shift+) don't claim while it has
    focus; bindings on registered controls (Files Panel, Quick Search) are
    unaffected. Verified with a SendKeys harness (F2 → Shift+E → Enter on a
    scratch file): before, file unchanged + sort flipped; after, file renamed
    to `E`.

Build note: if FPC dies with a random internal `EListError` in unmodified units,
run `./clean.sh && ./build.sh components` then rebuild — stale PPU state.
On Windows: `clean.bat` + `build.bat components`, then
`C:\lazarus\lazbuild.exe src\doublecmd.lpi --bm=release` (rename a running
`doublecmd.exe` to `doublecmd.exe.old` first, or linking fails with error 5).

18. **F8 and Shift+F8 = make directory, same as F7** (2026-10-12) — `src/uglobs.pas`
    `LoadDefaultHotkeyBindings`: `cm_MakeDir` is now `F7`, `F8`, `Shift+F8`
    (added via the `OldShortcuts=['F7']` overload so profiles that only have F7
    gain the rest); `cm_Delete` keeps only `Del`/`Shift+Del`.
    hkVersion 78 → 80; the `< 80` migration removes stock `F8`/`Shift+F8 →
    cm_Delete` and the interim v79 `F8 → cm_MakeDir` first (AddIfNotExists never
    overrides, item-12 lesson). The bottom function-key bar's `btnF8` now uses
    `Action = actMakeDir` (`src/fmain.lfm`); its click/right-click handlers
    (`cm_Delete`, trash context menu) were removed from `src/fmain.pas`.
    Verified with `--config-dir` on copies of a v78 and a v79 `shortcuts.scf`
    and on an empty dir: all end at Version 80 with the three MkDir keys.
    (Shift+E → `cm_SortByDate` was believed to be a working default here; it
    was not, see item 19.)

19. **Shift+E and Ctrl+U defaults really registered** (2026-12-24) — `src/uglobs.pas`
    Items 4 and 11 added a second key with `AddIfNotExists([key],[],cmd)`, which
    skips any command that already has a hotkey, so `Shift+E` (after `Ctrl+F5`)
    and `Ctrl+U` (after `F5`) were silently dropped. Both now use the
    `OldShortcuts` overload: `AddIfNotExists(['Shift+E'],'cm_SortByDate',['Ctrl+F5'],[])`.
    hkVersion 80 → 81 migrates existing profiles. Verified on a copy of a v80
    profile, an empty one, and one with Shift+E bound elsewhere (kept as is);
    a sent Shift+E changed the panel's sort to modification time.

20. **F4 = copy full path** (2026-12-24) — `src/uglobs.pas`, "Main" context:
    `F4` now runs `cm_CopyFullNamesToClip` (`Ctrl+Shift+C` still does too).
    hkVersion 81 → 82; the `< 82` migration removes only the stock
    `F4 → cm_Edit`. `cm_Edit` has no stock main-window key any more; F4 in Find
    Files and MultiRename is unchanged. Function-key bar `btnF4` in
    `src/fmain.lfm` uses `actCopyFullNamesToClip`, caption "Copy path".
    Bindings verified on a v81 profile, an empty one and one with a custom F4.

## Dropped

- `>cmd` terminal command in the palette — `>RunTerm` (existing `cm_RunTerm`) already
  covers it; user is fine with that.

## Not done from design-doc item 5

- Rename undo (Ctrl+Z) and inline wildcard pattern rename.
