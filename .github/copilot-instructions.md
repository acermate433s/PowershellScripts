# Copilot instructions

## Repository overview

This repository contains standalone PowerShell module files (`.psm1`), not a
single packaged module. Import the specific file needed for a task:

```powershell
Import-Module ./VideoUtilityModules.psm1
Import-Module ./TorrentsModules.psm1
Import-Module ./Mp3TagModules.psm1
Import-Module ./WorkNetworkModules.psm1
```

The modules are organized by operational domain:

- `VideoUtilityModules.psm1` wraps `ffmpeg`/`ffprobe` for video conversion,
  stabilization, scaling, color correction, muting, GIF creation, cutting,
  reversing, timelapse creation, concatenation, and dashcam-file copying.
- `TorrentsModules.psm1` renames media files inside torrent directories on a
  network share.
- `Mp3TagModules.psm1` lazily installs and loads the `TagLibSharp` NuGet
  assembly, then exposes MP3 tag inspection.
- `WorkNetworkModules.psm1` changes Windows DNS settings and adds local
  network routes.

Most video functions accept a source path from the pipeline and derive an
output name beside the source when `-Destination` is omitted. Video operations
shell out directly to `ffmpeg`; `Get-VideoLength` uses `ffprobe`. CUDA
parameter sets select NVIDIA hardware encoding, while the default path uses
`libx264` unless `-UseLibX265` is specified.

## Commands

There is currently no build script, test project, linter configuration, or
CI configuration in the repository. Use PowerShell 7 (`pwsh`), since the
modules use PowerShell 7 syntax such as the ternary operator.

Run a syntax/import smoke check for an individual module:

```powershell
pwsh -NoProfile -Command "Import-Module ./VideoUtilityModules.psm1 -Force"
```

Replace the module path to check another module. To inspect exported commands:

```powershell
pwsh -NoProfile -Command "Import-Module ./VideoUtilityModules.psm1; Get-Command -Module VideoUtilityModules"
```

No automated tests exist, so there is no single-test runner. When changing a
function, manually invoke that function with a representative input and
verify the generated output or system change. Video checks require `ffmpeg`
and `ffprobe` on `PATH`; MP3 tag functions may download `TagLibSharp` through
the PowerShell NuGet package provider on first use.

## Repository-specific conventions

- Keep each function in the domain module that owns it and explicitly expose
  it with `Export-ModuleMember` at the end of that module.
- Follow the existing `Invoke-*` naming for media transformations, `Get-*` for
  read-only queries, `Rename-*` for file renaming/copy workflows, and `Set-*`
  for machine/network configuration.
- Preserve pipeline support on file-oriented functions. Video sources commonly
  use `[Parameter(Mandatory = $true, ValueFromPipeline = $true)]`; MP3 tag
  lookup instead supports pipeline binding by the `Fullname` property.
- Preserve the current destination behavior: infer the source extension,
  append the operation-specific suffix when no destination is supplied, and
  resolve the result beside the source with `System.IO.Path`.
- External command arguments are written as direct PowerShell command calls
  with backtick line continuations. Keep ffmpeg filter strings and codec
  selection consistent between CPU and CUDA branches unless the behavior is
  intentionally changing.
- Functions that modify files or Windows networking are not dry-run wrappers:
  `Rename-DashcamVideos` copies files, torrent renaming uses `Rename-Item`, and
  `Set-DnsToPiHole`/`Set-LocalNetworkRoutes` change live system configuration.
  Treat these as side-effecting commands when testing or extending them.
- Use existing `Write-Verbose`/`Write-Error` patterns for user-visible
  diagnostics. `Get-Mp3Tags` reports the affected file and rethrows tag-read
  failures rather than returning a silent fallback.
- Keep Windows-specific assumptions intact in torrent/network code, including
  UNC paths, Windows networking cmdlets, the `Ethernet` interface alias, and
  PowerShell path semantics.
