# ImageGrab — Progress Log

## 2026-08-05 — GitHub guide and M3 Ultra visual QA refresh

Opened the signed app in macOS VMs hosted on the M3 Ultra, exercised the live
library, context menu, Quick View, annotation/Voxary flow, rearrange mode, OCR,
and capture strip, then replaced all six stale screenshots and added dedicated
OCR and Quick View assets. README is now a complete first-use and reference guide:
real hotkeys/timers, every tool, Voxary, permissions, storage/privacy, clipboard
payloads, build/release steps, and honest current limitations. `swift test` passes
88/88; a fresh release build verifies with Team `WAA9GY9XKP`, bundle identifier
`com.samueltucker.imagegrab`, arm64 architecture, and macOS 13 minimum deployment.

## 2026-08-05 — Voxary dictation enabled in text annotations

ImageGrab's in-place text editor now handles Voxary's synthetic Cmd+V directly,
without depending on an Edit menu (the app is menu-bar-only and has no main menu).
Selecting Text explains the two-step flow; once a text point is placed, a toast says
`Voxary ready — hold right ⌥ and speak`, and the editor exposes the same instruction
to Accessibility. Paste routing is covered with an isolated named pasteboard so tests
do not touch the user's live clipboard. 88/88 tests pass; the app was rebuilt,
installed, signed with Team `WAA9GY9XKP`, and relaunched from
`/Users/sam/Applications/ImageGrab.app`.

## 2026-08-04 — Preview window lands on the screen you captured on

Sam: capture started on the Dell, preview appeared on the MacBook.
Double bug in CapturePreviewWindow.init: NSScreen.main picked the
primary display (key-window screen, so effectively always the MacBook
for a menu-bar app), AND the centring maths ignored screen.frame.origin,
which is only (0,0) on the primary — either bug alone lands the window
on the MacBook. Now targets the screen containing the mouse (same
pattern as QuickViewPanel.screenContainingMouse) with main/screens[0]
fallback, centred via a pure origin-aware helper centeredWindowRect
covered by 3 unit tests (origin 0,0 / negative-x / positive-x screens).
86/86 tests. App rebuilt + installed, real-identity signature intact.

## 2026-07-29 — Text-tool swatch clarity (Sam: "black text on black background")

Callbacks were independent all along; the real regression was two
identical unlabeled swatch rows plus lost pre-redesign defaults. Restored
red foreground / white text-background defaults (token: textDefaults),
added textformat / a.square.fill glyph prefixes + per-picker tooltips,
and a click-through test asserting the two pickers keep distinct
properties and rings. 83/83 tests.

## 2026-07-29 — Invisible toolbar SOLVED: CALayer cornerRadius 999

Three rounds deep, the real cause: DesignTokens.Radius.pill (999) assigned
raw to CALayers 28-40pt tall renders those layers as NOTHING on macOS
(invalid radius > half-size; SwiftUI Capsule is safe by construction —
why MiniBar's identical design worked). Diagnosis path worth keeping:
offscreen render probe (colour-count in the band) + IMAGEGRAB_DEBUG_DUMP
live hierarchy proved geometry was perfect, isolating rendering; the
separators (no radius) drawing while every pill-radius view vanished was
the tell. Fix: Radius.pillFor(bounds) clamp + layout() overrides at all
sites; audit also clamped card radii for tiny captures. Probe now renders
the full window pixel-correct (13 -> 38 band colours). 82/82 tests.

## 2026-07-29 — Capsule round 2: solid fill; NSVisualEffectView eliminated

Round 1's frame-order fix was correct but insufficient: live app still drew
the band empty while the offscreen render probe showed 13 colours — the
live-only variable was NSVisualEffectView material rendering. Ruling:
HUDCapsule is now a plain NSView with a solid token fill (capsuleFillNS,
surface1 @ 0.92) — visually equivalent on the dark band, deterministic
everywhere. Diagnostics: IMAGEGRAB_DEBUG_DUMP=1 writes the live view
hierarchy to /tmp/imagegrab-dump.txt on preview setup. Render probe test
committed (offscreen band must show >2 colours). 82/82 tests.

## 2026-07-29 — Invisible annotation capsule fixed (Sam-reported, live)

The redesigned toolbar capsule rendered as an empty black band: the
NSVisualEffectView was created at zero frame, populated, then resized —
that order leaves the material hierarchy visually empty. Now created at
its final frame before controls are inserted (mirrors the working toast
path). Structural regression test added (capsule + every control has a
non-empty frame inside the bar) — note it cannot capture the render-order
failure itself without screen rendering. 81/81 tests.

## 2026-07-29 — Full redesign on token system (Kimi-designed, Sam-approved)

DesignTokens (3 dark surfaces, one accent #5E9EFF, radii/spacing sets, one
shadow) + shared components (IconButton/SwatchPicker/ThumbCard/HUDCapsule);
all 8 review proposals: dark-first surfaces (yellow canvas stroke gone),
floating HUD-capsule toolbar (NOPE! stamp now hand.raised.slash icon, sliders
in popover, hints as toasts), de-chromed grid (hover glass buttons, human
labels), one-accent button hierarchy, glass capture strip (148pt), popover
header/count-pill/footer, swatch selection states, spacing/type token pass.

Verifier (Sonnet, cross-vendor) caught in round 1: dropped per-capture delete
confirmation (blocker — permanent removeItem with no dialog), lost one-click
OCR/annotate, dead OCR feedback state, missing grid rename parity. All four
restored in rev1. Sanctioned deltas: Clear-All >5 confirmation, strip 220→148,
headline sentence-boundary improvement, count pill Mono 11 (not 10).

Workers: Codex Terra high (build) + medium (rev1); design source Kimi K3
review; behaviour-preservation verified pre/post-image by Sonnet. 80/80 tests.

## 2026-07-27 — Decision: ImageGrab becomes a panel in a unified mini-app bar

**Status: designed, not started. No code written yet.**

Source: annotated screenshot at
`~/Library/Application Support/ImageGrab/Captures/capture-20260727-144608.png`
(Sam's mark-up — green/blue/red boxes described below).

### The decision

Build a single host app — a thin icon **rail** docked to a screen edge (green in the
mark-up) plus a wider **panel** (blue) whose contents swap depending on which mini app is
selected in the rail. Each of Sam's menu-bar tools becomes one panel (red = the ImageGrab
entry), stacked in the rail as more are added.

**The bar replaces the standalone menu-bar apps.** This is settled — Sam confirmed it.
It is the load-bearing decision behind everything below: it is why the tools can be linked
in-process as SPM libraries rather than kept as separate processes talking over XPC.
Do not re-litigate it without asking; if it ever reverses, the architecture changes shape
completely (see "Rejected alternative").

Target repo: **`/Users/sam/repos/Tool-Bar/MiniBar`** — settled by Sam 2026-07-27. The host
sits inside the existing umbrella folder alongside Calc-Bar, ImageGrab and Rightclick-md,
which keeps local SPM path-dependencies trivial. The earlier `/repos/miniapp-bar-tool`
suggestion from the mark-up is **superseded**; do not create it.

### Architecture

One host app. One SPM library per tool. Each tool's library vends a small conformance:

```swift
protocol MiniApp {
    var icon: Image { get }      // rail button
    var title: String { get }
    func panelView() -> AnyView  // rendered into the blue panel
}
```

The host owns the rail, the docked window, selection state and panel width. Tools own
nothing but their own view. The docked window is an `NSPanel` — non-activating, floating
level, `collectionBehavior` including `.canJoinAllSpaces`. Plain AppKit, no novel
techniques required.

**Docking: right edge, auto-hiding** — settled by Sam 2026-07-27, matching the mark-up.
The rail reveals on hover at the screen edge, so the hover-reveal/hide timing and the
edge-trigger region are real UI work, not an afterthought. ImageGrab already has a
hot-corner reveal for its capture strip (`212a543`, "top-right band") — read that first
rather than inventing a second mechanism.

Per Sam's note in the mark-up: each tool's panel is a **compact/vertical variant of its
existing toolbar**, optimised for a tall narrow strip — not a straight reuse of the
horizontal menu-bar layout.

### Per-tool readiness (verified 2026-07-27)

| Tool | State | Work needed |
|---|---|---|
| **ImageGrab** | Already split: `ImageGrabKit` library (`Sources/ImageGrab/`) + `ImageGrab` executable (`Sources/ImageGrabApp/`) | Least — see below. **Start here.** |
| **Calc-Bar** | `Package.swift` declares an executable product only, no `.library` | Mechanical lib/exe split first (~1h) |
| **Rightclick-md** | No `Package.swift` at all | Needs SPM-ifying, or defer |
| **Sams-Ruler** | Repo exists at `/Users/sam/repos/Sams-Ruler` | Internals **not inspected** — audit before estimating |
| **VM-Watch** | Repo exists at `/Users/sam/repos/VM-Watch` | Internals **not inspected** — audit before estimating |
| **Voxary** (voice) | Repo exists at `/Users/sam/repos/Voxary` | Internals **not inspected** — audit before estimating |
| **CodexBar** | Third-party app by Peter Steinberger, installed at `/Applications/CodexBar.app` (`com.steipete.codexbar`). Not a repo Sam owns | Source is on GitHub — **check the licence**, then either vendor the source as a library or fall back to a rail launcher |
| **1Password** | Third-party, closed source — **cannot be embedded** | Rail launcher only (see below) |

ImageGrab is the first panel because the hard part is already done.
`ImageGrabPopoverView` (`Sources/ImageGrab/ImageGrabPopoverView.swift:4`) is a plain
SwiftUI view driven by `PopoverViewModel` with an `onClose` closure — it drops into a
panel with a vertical-layout variant and near-zero surgery. The current popover is sized
300×400 in `AppDelegate.swift:99`; the panel will want its own width.

### The 1Password ceiling

You cannot embed a *running* third-party app's UI. macOS has no API for it — remote view
controllers are extension-only, and there is no general "menu-bar panel" extension point.
1Password gets a rail button that launches it, deep-links via `onepassword://`, or shells
`op`. A launcher, not a panel. Don't burn time hunting for a workaround; there isn't one.

The ceiling is about **binaries, not authorship**. A third-party tool whose source is
available and is Swift/SPM-shaped (CodexBar) can be vendored into the host like any
first-party tool — subject to its licence, and accepting that Sam then owns the fork's
upkeep. Closed-source binaries (1Password) are the hard case.

### Known risks — read before writing code

1. **Code signing identity must be stable from day one.** Single process means the host
   needs the *union* of every tool's permissions: Screen Recording (ImageGrab),
   Accessibility (ruler), microphone (Voxary). This repo's `CLAUDE.md` documents the exact
   failure this causes — an ad-hoc signature changes the app's code identity on every
   rebuild and macOS silently revokes the TCC grant, presenting as "capture does nothing".
   Set up real-identity signing in the host's build script *before* the first TCC prompt,
   mirroring `Scripts/build_app.sh` (auto-detects Apple Development, Team `WAA9GY9XKP`).
2. **Crash coupling.** One tool taking a fault takes the whole bar down. Accepted cost of
   the in-process design; worth keeping panel code defensive.
3. **Capture UI can't be tested headlessly.** ImageGrab's preview/annotation window only
   appears after a real successful capture, so the panel needs manual end-to-end testing
   with working Screen Recording permission.
4. **Don't touch the `Opt+G` native capture path** (`screencapture -i -c`) while porting.
   Replacing it with `CaptureRegionSelector` has regressed before — see `CLAUDE.md` and
   `handover.md` "Critical Regression Note".

### Rejected alternative

Separate processes with the host rendering a declarative toolbar description over XPC.
Keeps permissions and crashes isolated, but constrains every tool to a fixed UI
vocabulary and adds substantial plumbing. Only worth revisiting if the standalone apps
must survive alongside the bar — which the decision above rules out.

### Next steps

1. Scaffold the host: SPM package, `NSPanel` + rail, `MiniApp` protocol, panel routing.
2. Real-identity signing in the host build script **before** first launch (risk 1).
3. ImageGrab as the first panel — vertical variant of `ImageGrabPopoverView`, consumed
   from `ImageGrabKit`.
4. Audit Sams-Ruler / VM-Watch / Voxary; split Calc-Bar into lib + exe.
5. Decide the retirement path for the standalone `.app` bundles once the bar covers a
   tool — including removing their stale TCC entries.

### Open questions — all three answered 2026-07-27

- ~~Host repo location?~~ → `/repos/Tool-Bar/MiniBar`.
- ~~What is "codex bar"?~~ → Peter Steinberger's CodexBar, installed locally, source on
  GitHub. Licence not yet checked.
- ~~Rail edge / auto-hide?~~ → Right edge, auto-hiding.

Nothing is now blocking the scaffold.

Rough shape: ~1–2 days for host shell + working ImageGrab panel, then a few hours per
additional tool that's already SPM-split.
