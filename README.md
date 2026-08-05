# ImageGrab

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-111827?logo=apple)](https://github.com/Samuel-Tucker/ImageGrab)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](Package.swift)
[![License: MIT](https://img.shields.io/badge/License-MIT-5E9EFF.svg)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/Samuel-Tucker/ImageGrab?display_name=tag)](https://github.com/Samuel-Tucker/ImageGrab/releases/latest)

ImageGrab is a fast, local-first macOS menu bar app for capturing a region or screen, marking it up, extracting text, and getting the result into another app.

It stays out of the Dock, keeps a visual shelf of the 50 most recent captures, and puts the complete capture-to-share workflow in one place.

![ImageGrab annotation editor with Voxary-ready text entry](Screenshots/preview-window.png)

The screenshots in this README were captured from the built app in a macOS virtual machine hosted on an Apple M3 Ultra.

## Contents

- [The workflow](#the-workflow)
- [Capture](#capture)
- [Preview and annotation editor](#preview-and-annotation-editor)
- [Voice-to-text with Voxary](#voice-to-text-with-voxary)
- [Rearrange mode](#rearrange-mode)
- [OCR](#ocr)
- [Capture library](#capture-library)
- [Quick View](#quick-view)
- [Capture strip](#capture-strip)
- [Sharing](#sharing)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Permissions](#permissions)
- [Storage and privacy](#storage-and-privacy)
- [Install](#install)
- [Build, test, and release](#build-test-and-release)
- [Current limitations](#current-limitations)

## The workflow

1. Launch ImageGrab. A camera/viewfinder icon appears in the macOS menu bar; there is no Dock icon.
2. Press `Ctrl+Cmd+G` to select a region, or `Opt+Cmd+G` to capture the full screen.
3. Review the result in the preview window.
4. Annotate, blur, rearrange, rename, or extract text if needed.
5. Choose **Save** or **Save & Copy**.
6. Open the menu bar library to preview, copy, drag, rename, edit, or remove the saved capture.

ImageGrab uses the native macOS `/usr/sbin/screencapture` process and opens the preview on the display where the capture was initiated.

## Capture

| Method | What it does |
|---|---|
| `Ctrl+Cmd+G` | Starts the recommended interactive region capture. Drag the native crosshair around the area you want. |
| `Opt+Cmd+G` | Captures the full screen. |
| `Opt+G` | Legacy/best-effort region shortcut. Some keyboard layouts or macOS services reserve it, so use `Ctrl+Cmd+G` if it does not fire. |
| Timer menu | In the library footer, choose **Now**, **3s**, **5s**, or **10s** before starting the next capture with a hotkey. |

Delayed captures display a countdown. Triggering capture again while a countdown is active cancels that countdown.

Press `Esc` while the native region selector is active to cancel without creating a capture.

## Preview and annotation editor

Every successful capture opens in the dark preview window before anything is saved. The bottom bar shows the image dimensions and PNG format, lets you change the filename, and provides the final actions:

| Action | Result |
|---|---|
| **Rearrange** | Switches to pixel-region rearrangement mode. |
| **Copy Text** | Runs Apple Vision OCR and opens a selectable recognized-text panel. |
| **Cancel** | Discards a new capture, or discards the current edit pass on an existing one. |
| **Save** | Saves the composited image as PNG. |
| **Save & Copy** | Saves the PNG and places image data, its local path, and its file URL on the clipboard. |

The annotation toolbar contains:

| Tool | How to use it |
|---|---|
| **Pen** | Drag to draw a freehand stroke. |
| **Box** | Drag between two corners to frame an area. |
| **Arrow** | Drag from tail to tip. Select Arrow again to adjust head size and tail thickness. |
| **Text** | Click once to create an editable text field. Return adds a new line; `Shift+Return` or `Esc` finishes editing. |
| **Blur** | Drag across sensitive content to apply a pixel blur. Select Blur again to change its strength. |
| **Numbered badge** | Click to place step markers `1`, `2`, `3` and so on. |
| **NOPE! stamp** | Click to place the high-contrast rejection stamp. |

![All ImageGrab annotation tools](Screenshots/annotations.png)

The first colour row controls pen, shape, badge, and text foreground colour. The second row controls the text background. Both include presets and a custom colour picker.

Annotations remain editable during the current preview session:

- Click an annotation to select it, then drag it to move it.
- Selecting an item restores its colour and tool-specific controls in the toolbar.
- Click text with the Text tool active, double-click it with another tool, or press `Return` while selected to reopen its editor.
- Press Backspace or Forward Delete to remove the selected annotation.
- Use `Cmd+Z` and `Cmd+Shift+Z` for undo and redo.
- Use `Cmd+=`, `Cmd+-`, or the scroll wheel to resize text while using or editing the Text tool.

Saving flattens the result into the PNG. Reopening a saved capture starts a new editable annotation pass on top of that flattened image.

## Voice-to-text with Voxary

Voxary is optional and remains a separate app. ImageGrab's Text tool is prepared to accept Voxary's dictated transcript directly in the active annotation editor.

1. Make sure Voxary is installed, running, and configured for its right-Option push-to-talk workflow.
2. Select **Text** in ImageGrab.
3. Click the image where the text should start. ImageGrab shows **“Voxary ready — hold right ⌥ and speak.”**
4. Hold the right Option key and speak.
5. Voxary's transcript is inserted at the current caret position as normal editable text.
6. Press `Shift+Return` or `Esc` to finish the annotation.

ImageGrab explicitly handles the plain `Cmd+V` event Voxary generates, so dictation works even though this menu-bar app has no conventional Edit menu. Ordinary clipboard paste continues to work in the same text field.

## Rearrange mode

Rearrange is a lightweight visual mock-up tool. It changes pixels rather than understanding objects in the image.

1. Click **Rearrange**.
2. Drag a marquee around the pixels you want to lift.
3. Drag the selected sprite to its new position.
4. Repeat as needed; use undo, redo, or Delete for corrections.
5. Click **Rearrange** again to return to annotations, or save the composite.

The source region becomes a visible hole and the lifted pixels remain movable until save. That makes the mode useful for quickly demonstrating a proposed layout change without opening a full image editor.

![A lifted screenshot region moved as a sprite](Screenshots/rearrange-mode.png)

## OCR

ImageGrab uses Apple's Vision framework with accurate recognition, language correction, and US English recognition enabled by default.

- In the preview window, **Copy Text** opens a panel with selectable recognized text and a **Copy** button.
- In the capture library, the text-scanner hover action or **Copy Text** context command recognizes and copies text directly, with success/no-text feedback on the card.
- No readable text is treated as a normal “no text found” result rather than an empty clipboard write.

![Apple Vision OCR result inside ImageGrab](Screenshots/ocr.png)

## Capture library

Click ImageGrab's menu bar icon to open the library. It is a dark two-column grid that keeps the 50 newest captures.

![ImageGrab capture library](Screenshots/popover-grid.png)

Hover a card to expose its quick actions. Depending on the card state, these include Quick View, copy, select, rename, OCR, and annotation editing. Drag the card itself to another app.

Right-click a capture for the complete command list:

- **Preview**
- **Copy Path**
- **Copy Text**
- **Edit Annotations**
- **Reveal in Finder**
- **Rename**
- **Select** or **Deselect**
- **Delete**

![ImageGrab capture context menu](Screenshots/context-menu.png)

Other library controls:

- The count beside **ImageGrab** shows how many captures are stored.
- The pin keeps the library open while you work or drag several captures.
- Multi-select adds a selection bar with **Copy All**.
- **Open Folder** opens the active captures directory in Finder.
- The timer controls the delay for the next capture.
- **Clear All** removes the library; when more than five captures exist, ImageGrab asks for confirmation first.
- The repeat-region button is visible but remains disabled until ImageGrab has a reusable region (see [Current limitations](#current-limitations)).

Deleting a capture removes its PNG from disk. **Clear All** cannot be undone.

## Quick View

Click the eye on a capture card to open a larger resizable preview without entering the annotation editor.

![ImageGrab Quick View panel](Screenshots/quick-view.png)

The preview follows the current display, can be pinned above other windows, and otherwise closes on `Esc` or when you click outside it.

## Capture strip

On the configured work display, moving the pointer into the top-right band slides down a full-width shelf of recent captures.

![ImageGrab hot-corner capture strip](Screenshots/capture-strip.png)

The strip does not activate ImageGrab or steal focus. You can preview a capture, copy its path, rename it inline, or drag it directly into the app underneath. It stays open during a drag or rename, closes with `Esc` or its close button, and hides after the pointer has remained away for 10 seconds.

The current build intentionally enables this trigger only when macOS reports a display whose localized name contains `DELL U4025QW`. Other displays continue to use the menu bar library. See [Current limitations](#current-limitations).

## Sharing

ImageGrab is designed around clipboard and drag-and-drop interoperability:

- **Save & Copy** publishes PNG image data plus the saved file path and file URL.
- **Copy Path** also carries image data when possible, so the same copy can paste into a terminal, Finder-aware field, browser upload surface, or image-aware app.
- **Copy All** publishes one pasteboard item per selected image.
- Drag providers advertise a PNG/file representation, image data, and a plain-text path.

This is intended to work with chat apps, email clients, Slack, Discord, browsers, Finder, terminals, Electron apps, and other macOS drop targets.

## Keyboard shortcuts

| Shortcut | Context | Action |
|---|---|---|
| `Ctrl+Cmd+G` | Global | Start region capture. |
| `Opt+G` | Global, best effort | Start region capture through the legacy/fallback route. |
| `Opt+Cmd+G` | Global | Start full-screen capture. |
| `Cmd+Z` | Preview | Undo the last annotation or rearrange action. |
| `Cmd+Shift+Z` | Preview | Redo the last undone action. |
| `Return` | Preview | Save & Copy. |
| `Return` | Active text editor | Insert a new line. |
| `Shift+Return` | Active text editor | Finish the text annotation. |
| `Return` | Selected text annotation | Reopen that annotation for editing. |
| `Cmd+=` / `Cmd+-` | Text tool/editor | Increase or decrease text size. |
| Scroll wheel | Text tool/editor | Adjust text size. |
| Backspace / Forward Delete | Selected annotation or sprite | Delete the selection. |
| `Esc` | Text editor/selection | Finish text editing or clear the selection first. |
| `Esc` | Preview/Quick View/strip | Cancel or close the current unpinned surface. |

## Permissions

macOS controls capture and global input access. ImageGrab asks only through the system permission prompts.

| Permission | Why it appears | Is it required? |
|---|---|---|
| **Screen Recording** | Lets the macOS screenshot process return screen pixels to ImageGrab. | Required if macOS prompts and captures do not reach the preview. |
| **Accessibility** | Supports the fallback global event route used by the legacy `Opt+G` shortcut. | Optional when `Ctrl+Cmd+G` and `Opt+Cmd+G` work for you. |
| **Input Monitoring** | Lets the fallback event tap observe `Opt+G` on systems where Carbon cannot register it. | Optional for the recommended shortcuts. |

If you denied a permission and need it later, open **System Settings → Privacy & Security**, enable ImageGrab in the relevant category, then quit and relaunch the app.

Voxary manages its own microphone and automation permissions separately; ImageGrab does not record audio.

## Storage and privacy

Fresh installations store captures and their metadata here:

```text
~/Library/Application Support/ImageGrab/Captures/
```

The directory contains PNG files, an atomic `.metadata.json` index, and temporary `.drag-exports` only when a nonstandard source format needs a PNG export for dragging.

Older development installations that already contain this directory keep using it for compatibility:

```text
~/repos/ImageGrab/captures/
```

ImageGrab has no account, analytics service, upload API, or cloud storage. Captures stay on the Mac unless you copy, drag, or upload them yourself. OCR uses Apple Vision locally. Voxary integration receives text through the clipboard; ImageGrab itself never receives microphone audio.

## Install

### GitHub Release

Download the latest assets from [GitHub Releases](https://github.com/Samuel-Tucker/ImageGrab/releases/latest):

- `ImageGrab-<version>.dmg` — open it and drag ImageGrab into `/Applications`.
- `ImageGrab-<version>-macOS.zip` — direct app bundle archive.
- `SHA256SUMS` — checksums for the published assets.

Public release assets may lag the newest source changes. Check the release date and notes if you need a feature documented on the repository's current branch.

### Build the current source

```sh
git clone https://github.com/Samuel-Tucker/ImageGrab.git
cd ImageGrab
./Scripts/build_app.sh
open "$HOME/Applications/ImageGrab.app"
```

The build script creates `~/Applications/ImageGrab.app`, registers it with Launch Services, and uses a real local codesigning identity when one is available. Otherwise, it applies an ad-hoc signature.

### Gatekeeper note

The smoothest public install requires Developer ID signing and notarization. If macOS warns about an unsigned or unnotarized build:

1. Move `ImageGrab.app` to `/Applications`.
2. Right-click it and choose **Open**.
3. Confirm the warning once.

If macOS still blocks a build you trust:

```sh
xattr -dr com.apple.quarantine /Applications/ImageGrab.app
```

## Build, test, and release

Requirements: macOS 13 or newer, Xcode command-line tools, and Swift 6.

Run the test suite:

```sh
swift test
```

Build a temporary review app without replacing your normal installation:

```sh
APP_DIR=/tmp/ImageGrab.app REGISTER_APP=0 ./Scripts/build_app.sh
open /tmp/ImageGrab.app
```

Build release assets for local verification:

```sh
DIST_DIR=/tmp/imagegrab-release SIGN_IDENTITY=none \
  ./Scripts/build_release_assets.sh 0.1.0
```

The release script produces a `.zip`, `.dmg`, and `SHA256SUMS`, then smoke-checks the archive, disk image, app signature, Applications shortcut, and checksums. Signing/notarization setup is documented in [docs/releasing.md](docs/releasing.md).

### Code layout

| Area | Main files |
|---|---|
| App lifecycle, capture, shortcuts, strip | `AppDelegate.swift`, `GlobalHotKeyManager.swift`, `RegionHotKeyEventTap.swift`, `CaptureStripWindow.swift` |
| Library UI and sharing | `ImageGrabPopoverView.swift`, `PopoverViewModel.swift`, `CapturePasteboardWriter.swift`, `QuickViewPanel.swift` |
| Preview and annotations | `CaptureOverlayWindow.swift`, `AnnotationOverlayView.swift` |
| Rearrangement | `SpriteLayerView.swift` |
| OCR | `TextRecognizer.swift`, `OCRResultPresenter.swift`, `OCRResultPopover.swift` |
| Persistence | `CaptureStore.swift` |
| Shared visual system | `DesignTokens.swift`, `SharedComponents.swift` |

The Swift package exposes `ImageGrabKit` plus the `ImageGrab` executable. The app combines SwiftUI for the library/strip with AppKit for global hotkeys, windows, editing, pasteboard, and drag-and-drop behavior.

The repository also contains an optional local Qwen development harness. See [docs/qwen-harness.md](docs/qwen-harness.md); it validates generated patches with `git apply --check` and never applies them automatically.

## Current limitations

- **Repeat Last Region:** the footer control and tested region model exist, but the current native interactive capture route does not retain the selected rectangle, so the control normally remains disabled.
- **Capture strip display:** automatic top-right activation is currently scoped to a display named `DELL U4025QW`; there is not yet a user-facing display picker.
- **Flattened edits:** annotation and rearrange layers are composited into the PNG at save time rather than stored as a separate editable project document.
- **Release signing:** downloads without Developer ID signing and notarization can require the one-time Gatekeeper steps above.
- **Voxary:** voice input requires the separately installed Voxary app. ImageGrab provides the compatible active text editor but does not include a speech recognizer itself.

## License

[MIT](LICENSE)
