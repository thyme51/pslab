# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Personal PowerShell lab (Windows, PowerShell 7). No build step, no module manifest, no package dependencies. Scripts are run directly from the repo root, e.g. from the VS Code PowerShell terminal.

Two kinds of scripts live in `scripts/`:

1. **`Organize-SamsungCamera.ps1`** — the main, spec-driven project. Archives phone camera media into a `YYYY\YYYY-MM` tree. The design and phased roadmap are in `docs/photo-organizer-spec.md`; read it before changing this script.
2. **Ad-hoc one-off scripts** (`rename-*.ps1`, `shift-timestamp-filenames.ps1`) and `Tetris.ps1` (console game). These are standalone and don't share code with the organizer.

## Running

```powershell
# Organizer, dry-run against local test data (writes plan/summary CSVs to .\logs\)
.\scripts\Organize-SamsungCamera.ps1 -SourceCameraPath .\data\in -ArchiveRoot .\data\out -KeepMonths 6 -Verbose

# Test-run catalog (collections: smoke | verbose | all)
.\scripts\test-runs\Organize-SamsungCamera\Invoke-OrganizeSamsungCameraTestRuns.ps1 -Collection smoke -ListOnly   # print commands only
.\scripts\test-runs\Organize-SamsungCamera\Invoke-OrganizeSamsungCameraTestRuns.ps1 -Collection smoke             # execute; exit 1 on any failure
```

Note: the README documents a `-Run` switch for the test-run script, but the script actually has `-ListOnly` and **executes by default**. Trust the script.

There are no Pester tests yet (`tests/` is empty; Pester is listed as a backlog item in the spec). The test-run catalog is the only regression check — it runs the organizer against `data\in` (sample JPGs) and `data\in-empty` and reports success/failure per case. The test-run script can't select a single case: to run just one, use `-ListOnly` and paste the printed command for it. New cases go in the `$testsSmoke` / `$testsVerbose` arrays.

## Organizer architecture and current state

- Implemented: **Phase 1 only** (scan + plan). It recursively scans the source, filters by extension, decides `Archive` vs `Keep` against a cutoff, and writes `logs\plan-<ts>.csv` and `logs\summary-<ts>.csv`. `-Apply` and `-Move` are accepted and echoed but **no file operations are implemented yet**.
- Cutoff: `KeepMonths=6` keeps the current month plus the previous 5 (start-of-month based, see `Get-CutoffDate`).
- Date source: currently `LastWriteTime` only. The spec's v1.0 decision is EXIF `DateTimeOriginal` first, `LastWriteTime` fallback — not yet implemented.
- Log location is derived from the script's location (`Split-Path -Parent $PSScriptRoot` → `<repo>\logs`), not the current directory.
- `Write-CsvWithHeaders` always writes a header row so empty runs still produce valid CSVs; keep using it for new CSV outputs.
- Spec-mandated invariants for later phases: dry-run by default, changes only with `-Apply`; idempotent re-runs; collisions skip identical files (SHA256 in Phase 3) or get a deterministic new name; the spec's logging section lists the target CSV columns (`SourcePath, PhotoDate, YearMonth, CutoffDate, PlannedAction, TargetPath, Result, Notes`).
- Uses `Set-StrictMode -Version Latest` and `$ErrorActionPreference = 'Stop'`; wrap possibly-scalar results in `@(...)` before `.Count`.
- No external/online modules (spec non-goal).

## Safety notes

- Parameter defaults in all scripts point at **real personal folders** (OneDrive camera folder, `C:\Ukraine`, `OneDrive\Videoer`). When running anything, always pass explicit paths to `.\data\...` or a scratch folder unless the user asks otherwise.
- The ad-hoc rename scripts **rename by default**; their `-WhatIf` is a custom `[switch]`, not `SupportsShouldProcess`. Run with `-WhatIf` first.
- `rename-videos-by-timestamp.ps1` requires `ffprobe` (ffmpeg) on PATH; `rename-gopro-photos.ps1` reads EXIF via `System.Drawing`.
- `data/`, `logs/` and all media extensions are gitignored, but the sample JPGs in `data/in` and `data/out` were committed earlier and are still tracked. Don't add new media or generated CSVs to git, and don't modify or `git rm` the tracked samples unless the user asks.
- `data/out` is already populated (including Explorer-style `name (1).jpg` duplicates), which makes it useful collision test data for Phase 3. Don't clean it up.

## Conventions

- Ad-hoc scripts have comments and console messages in Danish (ASCII-transliterated: `oe`, `aa`, `ae`); match the surrounding language when editing them. The organizer and docs are in English.
- Archive folder layout is `<ArchiveRoot>\YYYY\YYYY-MM\`.
