# Navigation, focus and keyboard — the audit

tvOS has no mouse and no tab bar you can trust, so every route, every back press
and every keyboard is explicit. This is the map, plus what was fixed in this pass.

## 1 · The routes

```
Launch ──(2.7 s cap)──▶ Who's watching? ──pick──▶ Home
                                                   │
   ┌───────────────────────────────────────────────┤ top bar (always reachable with ▲)
   │                                               │
 Home ◀──▶ Search ◀──▶ Settings                    │
   │                                               │
   └─ card ─▶ Title ──┬─ cast card ─▶ Person ──┬─ studio ─▶ Studio ─▶ Title …
                      ├─ studio ────▶ Studio ──┘              └─ person ─▶ Person …
                      ├─ version ───▶ Player
                      ├─ trailer ───▶ Player
                      └─ similar ───▶ Title (push again)
```

## 2 · The back button, one policy

`Router.exit()` in `Infinite/App/AppState.swift`, attached once to `MainShell`
(`Infinite/App/RootView.swift`) so **no screen can disagree**:

| Where you are | Menu does |
|---|---|
| Player, sheet open | closes the sheet, playback resumes |
| Player, no sheet | closes the player, back to where you were |
| Title / Person / Studio | pops one page |
| Search or Settings | back to Home |
| Home | Who's watching? (you are never stuck, and never dumped out of the app by accident) |
| Who's watching? | system default (exits) |
| any text field focused | the **system dismisses the keyboard first**, then the rules above apply |

Two bugs found and fixed here:

* **Double-pop.** `Details`, `Person` and `Studio` each had their own
  `.onExitCommand { pop() }` *and* the shell had one — one press could pop twice.
  The per-screen handlers are gone, and `exit()` is debounced to 280 ms so a stray
  duplicate can never double-navigate.
* **Profile change left the stack behind.** Picking a profile now resets the
  stack to Home, so a new profile never lands on the previous one's detail page.

## 3 · Focus — nothing opens with no focus

| Screen | Where focus starts | How |
|---|---|---|
| Launch | — | auto-advances |
| Who's watching? | first profile tile | system default (first focusable) |
| Home | Play on the hero | system default (hero is the first control in every layout) |
| Title | Play / Resume | system default |
| Search | **the text field** | `@FocusState` + `.prefersDefaultFocus(in: searchScope)` + auto-focus 0.45 s after arrival |
| Settings | **the current section in the sidebar** | `@FocusState` scope + `.prefersDefaultFocus(item == section)` |
| Player | the transport row | system default; auto-hides after 4.5 s |

Also fixed: switching Settings section now resets the content scroll to the top
(`.id(section.rawValue)`), so you never land halfway down a section.

## 4 · Every text field, and its keyboard

| Field | File | Focus | Keyboard | Get out |
|---|---|---|---|---|
| Search — “Ask for anything” | `Views/Search/SearchScreen.swift` | auto-focus on arrival, with a white focus ring on the container | yes, opens immediately | Menu closes it; `Submit` on the keyboard runs the search and **also drops focus** so results are visible |
| Server address | `Views/Settings/SettingsControls.swift` → `TextEntrySheet` | auto-focus 0.45 s after the sheet opens | yes | Menu → Cancel (the sheet's own `.onExitCommand`), or Save / Cancel buttons |
| Access token (secure) | same | same | yes | same |
| Stylesheet (.vertical) | `Views/Settings/SettingsScreen.swift` → `TextEditorBox` | tap the box; focus ring turns on | yes | Menu closes the keyboard, then the **Done** button, or just move focus away |

Bugs found and fixed:

* **Cancel saved.** The old `TextEntrySheet` called `onSave` for both buttons.
  It now takes `onSave` *and* `onCancel`; Cancel discards the draft.
* **No keyboard on arrival.** Both sheets now focus the field after a short delay
  (necessary on tvOS — focusing during `onAppear` is silently dropped), so the
  keyboard is up without the user hunting for the field with the remote.
* **Editing state was invisible.** Each field now shows a hint line
  (“Press Menu to close the keyboard…”) and a focus ring.

## 5 · Things that are deliberately not navigation

* Cards never start playback — a card opens the title, only **Play** plays.
* The player never pushes a screen; every menu inside it is a sheet, so leaving
  the player is always one Menu press.
* Settings rows never navigate except three actions that say so (Manage profiles,
  Open editor) — those toast, they do not jump.

## 6 · How to verify on the device in two minutes

1. Launch → pick a profile → you are on Home with Play focused.
2. ▼ through a rail, ⏎ on a poster → Title. Press **Menu** → Home.
3. Home → ▲ ▲ → **Search**. The keyboard should already be up. Type, press
   **Submit**, keyboard closes, results appear. ⏎ on a poster → Title, Menu → back
   to **Search with your sentence still there**.
4. Title → ▼ to Cast → ⏎ on a face → Person. **Menu** → Title. **Menu** → Home.
5. Home → ▲ ▲ → **Settings**. The current section is focused. Pick *Server* → the
   address row → ⏎ → keyboard opens → type → **Menu** (keyboard closes) →
   **Save**. Re-open: the new address is there. **Cancel** must *not* save.
6. Settings → *Theme & custom CSS* → the stylesheet box → type → **Done**.
7. Open a title → **Play** → player. **Menu** with no sheet open → you are back on
   the title page, not on Home.
