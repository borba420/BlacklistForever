# Blacklisted: Forever development previews

Run from PowerShell on Windows:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/render_blacklist_preview.ps1 -Mode main
```

Modes: `main`, `chat`, `whisper`, `alert`, `empty`. The renderer executes `tools/preview_blacklist.lua` through the existing Fengari test runner, captures the actual addon's UI geometry and styles, and draws an approximate PNG using Windows System.Drawing. Outputs are `output/blacklist-preview-<mode>.png` and matching JSON. Sample names and chat are synthetic.

These are development previews, not game screenshots. Fonts are approximated, native scrollbars are omitted, and inline color codes are stripped. Rendering cannot validate WoW taint restrictions, actual texture loading, or Leatrix's live button collector. The addon itself does not load these tools. No additional Python packages are needed.

The renderer uses `artwork/blacklist-ledger.png` as the preview source for the matching game texture `Media/Emblem.tga`.
