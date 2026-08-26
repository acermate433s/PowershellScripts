# PowerShell Scripts

Reusable PowerShell modules for video processing, torrent file management,
MP3 metadata, and Windows network configuration.

## Requirements

- PowerShell 7 (`pwsh`)
- Windows for `TorrentsModules.psm1` and `WorkNetworkModules.psm1`
- [FFmpeg](https://ffmpeg.org/) (`ffmpeg` and `ffprobe` on `PATH`) for video
  functions
- PowerShell NuGet package support for the first use of MP3 tag functions

Import the module you need from the repository directory:

```powershell
Import-Module ./VideoUtilityModules.psm1
Import-Module ./TorrentsModules.psm1
Import-Module ./Mp3TagModules.psm1
Import-Module ./WorkNetworkModules.psm1
```

Most file-processing functions accept pipeline input. Paths may be absolute or
relative to the current directory.

## VideoUtilityModules.psm1

### `Invoke-StabilizeVideo`

Detects camera motion and creates a stabilized video. By default, the
transformation file is generated automatically and the output is written next
to the source with a `_Stabilized` suffix.

```powershell
Invoke-StabilizeVideo -Source .\input.mp4
Invoke-StabilizeVideo -Source .\input.mp4 -Destination stabilized.mp4 -Scale 1080
Invoke-StabilizeVideo -Source .\input.mp4 -UseCuda -CudaLookAhead 30
Invoke-StabilizeVideo -Source .\input.mp4 -TransformFile .\input.trf -SkipTransform
```

Important parameters include `-Threads`, `-StepSize`, `-Shakiness`,
`-Accuracy`, `-UseLibX265`, and `-ConstantRateFactor`.

### `Invoke-ScaleVideo`

Scales a video to the requested height while preserving its aspect ratio. The
default output uses the source name with `_<Scale>` appended.

```powershell
Invoke-ScaleVideo -Source .\input.mp4
Invoke-ScaleVideo -Source .\input.mp4 -Scale 1080 -Destination output.mp4
Invoke-ScaleVideo -Source .\input.mp4 -Scale 720 -UseCuda
Invoke-ScaleVideo -Source .\input.mp4 -UseLibX265 -ConstantRateFactor 20
```

### `Invoke-ColorCorrectVideo`

Adjusts contrast, brightness, saturation, and gamma. The default output has a
`_ColorCorrect` suffix.

```powershell
Invoke-ColorCorrectVideo -Source .\input.mp4
Invoke-ColorCorrectVideo -Source .\input.mp4 `
    -Contrast 1.2 -Brightness 0.05 -Saturation 1.1 -Gamma 1.0 `
    -Destination corrected.mp4
```

`-Contrast` accepts values from `-1000` to `1000`; `-Brightness` from `-1` to
`1`; `-Saturation` from `0` to `3`; and `-Gamma` from `0.1` to `10`.

### `Invoke-MuteVideo`

Copies a video without its audio stream. The default output has a `_Muted`
suffix.

```powershell
Invoke-MuteVideo -Source .\input.mp4
Invoke-MuteVideo -Source .\input.mp4 -Destination silent.mp4
```

### `Invoke-ConvertVideoToGif`

Converts a segment of a video to a looping GIF. `-Length` is required and is
specified in seconds.

```powershell
Invoke-ConvertVideoToGif -Source .\input.mp4 -Start 10 -Length 5
Invoke-ConvertVideoToGif -Source .\input.mp4 `
    -Start 30 -Length 8 -Fps 12 -Scale 640 -Destination clip.gif
```

### `Get-VideoLength`

Returns the duration of the first video stream in seconds.

```powershell
$seconds = Get-VideoLength -Source .\input.mp4
Get-ChildItem *.mp4 | ForEach-Object {
    '{0}: {1} seconds' -f $_.Name, (Get-VideoLength -Source $_.FullName)
}
```

### `Invoke-CutVideo`

Extracts a segment using stream copying. `-End` is required and represents the
ending time in seconds.

```powershell
Invoke-CutVideo -Source .\input.mp4 -Start 30 -End 60
Invoke-CutVideo -Source .\input.mp4 -Start 30 -End 60 -Destination segment.mp4
```

### `Invoke-ReverseVideo`

Creates a reversed video with a `_Reversed` suffix.

```powershell
Invoke-ReverseVideo -Source .\input.mp4
Invoke-ReverseVideo -Source .\input.mp4 -Destination reversed.mp4
```

### `Invoke-CreateTimelapse`

Creates a video from an image sequence. The default input pattern is
`FHD%d.JPG`, and the default output is `Timelapse.mp4`.

```powershell
Invoke-CreateTimelapse
Invoke-CreateTimelapse -Pattern 'IMG_%04d.JPG' -StartNumber 1 `
    -FrameRate 30 -Resolution 1920x1080 -Destination trip.mp4
Invoke-CreateTimelapse -UseLibX265 -Compression 20
```

Supported resolutions are `1920x1080`, `1280x720`, `2560x1440`, and `854x480`.

### `Rename-DashcamVideos`

Copies `.mp4` files in the current directory to names based on their creation
date, such as `2026-08-26-Front-01.mp4`. Existing files are not removed.

```powershell
Set-Location C:\Dashcam\Recordings
Rename-DashcamVideos -Verbose
```

### `Join-Videos`

Concatenates videos with FFmpeg's concat demuxer. The input paths are supplied
as an array or through the pipeline.

```powershell
Join-Videos -Videos .\part1.mp4, .\part2.mp4 -Destination combined.mp4
Get-ChildItem .\parts\*.mp4 | Select-Object -ExpandProperty FullName |
    Join-Videos -Destination combined.mp4
```

The source videos should use compatible codecs and stream layouts.

## TorrentsModules.psm1

### `Rename-Torrents`

Processes immediate subdirectories whose names end in a four-digit year, then
renames supported media files (`.mp4`, `.srt`, `.mkv`, and `.mov`) and the
containing directory to the matching title.

```powershell
Rename-Torrents
Rename-Torrents -Path '\\SHARE\Public\downloads\torrents'
```

This performs live renames on the specified path.

## Mp3TagModules.psm1

### `Install-TagLibSharp`

Installs the `TagLibSharp` NuGet package for the current user and loads its
assembly. Normally `Get-Mp3Tags` performs this setup automatically.

```powershell
Install-TagLibSharp
```

### `Test-TagLib`

Returns `$true` when the TagLibSharp assembly is loaded; otherwise returns
`$false`.

```powershell
if (-not (Test-TagLib)) {
    Install-TagLibSharp
}
```

### `Get-Mp3Tags`

Reads the tag object from an MP3 file. It accepts a path through the `Fullname`
property, so `Get-ChildItem` output can be piped directly to it.

```powershell
Get-Mp3Tags -Fullname .\song.mp3
Get-ChildItem .\Music -Filter *.mp3 -Recurse | Get-Mp3Tags
```

## WorkNetworkModules.psm1

### `Set-DnsToPiHole`

Sets DNS servers on all discovered Windows network interfaces, updates the
global suffix search list, and clears the DNS client cache. The defaults are
`192.168.1.2`, `1.1.1.1`, and `1.0.0.1`.

```powershell
Set-DnsToPiHole
Set-DnsToPiHole -Dnses '192.168.1.2', '9.9.9.9'
```

Run this with the permissions required to change network settings.

### `Set-LocalNetworkRoutes`

Adds `/32` routes for `192.168.1.2` through `192.168.1.<UpTo>` through the
`Ethernet` interface and `192.168.1.1` gateway. The default upper bound is 64.

```powershell
Set-LocalNetworkRoutes
Set-LocalNetworkRoutes -UpTo 32
```

This changes the local routing table and assumes the interface and gateway
names used by the function are present.

## Validation

There is no automated test suite or build script. Import a module to perform a
basic syntax check:

```powershell
pwsh -NoProfile -Command "Import-Module ./VideoUtilityModules.psm1 -Force"
```

For media functions, verify behavior with a representative media file and
confirm that `ffmpeg` and `ffprobe` are available:

```powershell
ffmpeg -version
ffprobe -version
```
