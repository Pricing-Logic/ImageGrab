# North star

ImageGrab is Sam's macOS menu-bar screenshot tool: global-hotkey region/full-screen capture, preview-before-save, annotate (pen/box/arrow/blur/OCR text), then drag straight into chat, email, or a browser. The one job: capture-to-shareable-image in seconds, no friction.

Every change must protect: the capture hotkey actually firing (region + full-screen, incl. the legacy `Opt+G` path) and the code-signing identity staying stable across rebuilds — an ad-hoc re-sign silently kills the Screen Recording TCC grant and capture goes dark with no visible error. Never regress `Opt+G` onto the custom region selector without full manual end-to-end testing.

<!-- proposed by fable-boss from repo docs on 2026-07-27 — Sam to confirm -->
