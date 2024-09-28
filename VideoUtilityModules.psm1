using namespace System.IO
function Invoke-StabilizeVideo {
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string] $Source,
        [string] $Destination = "",
        [string] $TransformFile = "",
        [int] $Scale = 0,
        [int] $Threads = 4,
        [switch] $SkipTransform,
        [int] $StepSize = 32,
        [int] $Shakiness = 10,
        [int] $Accuracy = 15,
        [Parameter(ParameterSetName = "Cuda")][switch] $UseCuda,
        [Parameter(ParameterSetName = "Cuda")][int] $CudaLookAhead = 20,
        [Parameter(ParameterSetName = "Cuda")][switch] $CudaUseTemporalAq,
        [switch] $UseLibX265,
        [int] $ConstantRateFactor = 23
    )[string]

    if ([String]::IsNullOrEmpty($TransformFile)) {
        $TransformFile = "$([Path]::GetFileNameWithoutExtension($Source)).trf"
    }
    if (-not $SkipTransform) {
        ffmpeg -y `
            -i $Source `
            -vf vidstabdetect=stepsize=$($StepSize):shakiness=$($Shakiness):accuracy=$($Accuracy):result=$TransformFile `
            -f null `
            -
    }

    if (Test-Path $TransformFile) {
        $SourceExtension = [Path]::GetExtension($Source)
        if ([String]::IsNullOrEmpty($Destination)) {
            $Destination = "$([Path]::GetFileNameWithoutExtension($Source))_Stabilized$($SourceExtension)"
        }
        if ([String]::IsNullOrEmpty([Path]::GetExtension($Destination))) {
            $Destination = [Path]::ChangeExtension($Destination, $SourceExtension)
        }
        $Destination = [Path]::Combine([Path]::GetDirectoryName($Source), $Destination)

        if (-not $UseCuda) {
            ffmpeg -y `
                -threads $Threads `
                -i $Source `
                -vf "vidstabtransform=input=$($TransformFile):zoom=0:smoothing=10,unsharp=5:5:0.8:3:3:0.4,scale=-1:$($Scale -eq 0 ? -1 : $Scale)" `
                -vcodec $($UseLibX265 ? "libx265" : "libx264") `
                -crf $ConstantRateFactor `
                -tune grain `
                -acodec copy `
                -preset slow `
                $Destination
        }
        else {
            ffmpeg -y `
                -vsync 0 `
                -hwaccel cuda `
                -hwaccel_output_format h264_nvenc `
                -threads $Threads `
                -i $Source `
                -c:a copy `
                -c:v h264_nvenc `
                -vf "vidstabtransform=input=$($TransformFile):zoom=0:smoothing=10,unsharp=5:5:0.8:3:3:0.4,scale=-1:$($Scale -eq 0 ? -1 : $Scale)" `
                -tune grain `
                -preset slow `
                -profile:v high `
                -rc-lookahead $CudaLookAhead `
                -temporal_aq $($CudaUseTemporalAq ? 1 : 0) `
                $Destination
        }

        if (-not $SkipTransform) {
            Remove-Item $TransformFile
        }
    }

    Return $Destination
}

function Invoke-ScaleVideo {
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string] $Source,
        [string] $Destination = "",
        [int] $Scale = 720,
        [int] $ConstantRateFactor = 24,
        [Parameter(ParameterSetName = "Cuda")][switch] $UseCuda,
        [Parameter(ParameterSetName = "Cuda")][int] $CudaLookAhead = 20,
        [Parameter(ParameterSetName = "Cuda")][switch] $CudaUseTemporalAq,
        [switch] $UseLibX265
    )[string]

    $SourceExtension = [Path]::GetExtension($Source)
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([Path]::GetFileNameWithoutExtension($Source))_$($Scale)$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([Path]::GetExtension($Destination))) {
        $Destination = [Path]::ChangeExtension($Destination, $SourceExtension)
    }
    $Destination = [Path]::Combine([Path]::GetDirectoryName($Source), $Destination)

    if (-not $UseCuda) {
        ffmpeg -y `
            -threads 4 `
            -i $Source `
            -vf scale=-2:$($Scale) `
            -vcodec $($UseLibX265 ? "libx265" : "libx264") `
            -preset slow `
            -crf $ConstantRateFactor `
            $Destination
    }
    else {
        ffmpeg -y `
            -vsync 0 `
            -hwaccel cuda `
            -hwaccel_output_format h264_nvenc `
            -i $Source `
            -c:a copy `
            -c:v h264_nvenc `
            -vf scale=-1:$($Scale) `
            -preset slow `
            -profile:v high `
            -rc-lookahead $CudaLookAhead `
            -temporal_aq $($CudaUseTemporalAq ? 1 : 0) `
            $Destination
    }

    Return $Destination
}

function Invoke-ColorCorrectVideo {
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string] $Source,
        [string] $Destination = "",
        [ValidateRange(-1000, 1000)] [int] $Contrast = 1,
        [ValidateRange(-1, 1)] [decimal] $Brightness = 0,
        [ValidateRange(0, 3)] [decimal] $Saturation = 1,
        [ValidateRange(0.1, 10)] [decimal] $Gamma = 1,
        [switch] $UseLibX265,
        [int] $ConstantRateFactor = 23
    )[string]

    $SourceExtension = [Path]::GetExtension($Source)
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([Path]::GetFileNameWithoutExtension($Source))_ColorCorrect$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([Path]::GetExtension($Destination))) {
        $Destination = [Path]::ChangeExtension($Destination, $SourceExtension)
    }
    $Destination = [Path]::Combine([Path]::GetDirectoryName($Source), $Destination)

    ffmpeg -y `
        -threads 4 `
        -i $Source `
        -vcodec $($UseLibX265 ? "libx265" : "libx264") `
        -crf $ConstantRateFactor `
        -preset slow `
        -vf eq=contrast=$($Contrast):brightness=$($Brightness):saturation=$($Saturation):gamma=$($Gamma) `
        -c:a copy `
        $Destination

    Return $Destination
}

function Invoke-MuteVideo {
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string] $Source,
        [string] $Destination = ""
    )[string]

    $SourceExtension = [Path]::GetExtension($Source)
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([Path]::GetFileNameWithoutExtension($Source))_Muted$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([Path]::GetExtension($Destination))) {
        $Destination = [Path]::ChangeExtension($Destination, $SourceExtension)
    }
    $Destination = [Path]::Combine([Path]::GetDirectoryName($Source), $Destination)

    ffmpeg -y `
        -threads 4 `
        -i $Source `
        -c copy `
        -an `
        $Destination

    Return $Destination
}

function Invoke-ConvertVideoToGif {
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string] $Source,
        [string] $Destination = "",
        [int] $Start = 0,
        [Parameter(Mandatory = $true)] [int] $Length,
        [int] $Fps = 15,
        [int] $Scale = -1
    )

    $SourceExtension = ".gif"
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([Path]::GetFileNameWithoutExtension($Source))$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([Path]::GetExtension($Destination))) {
        $Destination = [Path]::ChangeExtension($Destination, $SourceExtension)
    }
    $Destination = [Path]::Combine([Path]::GetDirectoryName($Source), $Destination)

    ffmpeg -y `
        -ss $Start `
        -t $Length `
        -i $Source `
        -vf "fps=$Fps,scale=$($Scale):-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" `
        -loop 0 `
        $Destination
}

function Get-VideoLength {
    param (
        [Parameter(Mandatory = $true)] [string] $Source
    )[decimal]

    Return (ffprobe -v error `
            -select_streams v:0 -show_entries stream=duration `
            -of default=noprint_wrappers=1:nokey=1 `
            $Source)
}

function Invoke-CutVideo {
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string] $Source,
        [string] $Destination = "",
        [int] $Start = 0,
        [Parameter(Mandatory = $true)] [int] $End
    )[string]

    $StartTime = [System.String]::Format([System.TimeSpan]::FromSeconds($Start)).ToString()
    $EndTime = [System.String]::Format([System.TimeSpan]::FromSeconds($End)).ToString()

    $SourceExtension = [Path]::GetExtension($Source)
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([Path]::GetFileNameWithoutExtension($Source))_Cut$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([Path]::GetExtension($Destination))) {
        $Destination = [Path]::ChangeExtension($Destination, $SourceExtension)
    }
    $Destination = [Path]::Combine([Path]::GetDirectoryName($Source), $Destination)

    ffmpeg -ss $StartTime `
        -i $Source `
        -to $EndTime `
        -c copy `
        $Destination

    Return $Destination
}

function Invoke-ReverseVideo {
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string] $Source,
        [string] $Destination = ""
    )[string]

    $SourceExtension = [Path]::GetExtension($Source)
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([Path]::GetFileNameWithoutExtension($Source))_Reversed$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([Path]::GetExtension($Destination))) {
        $Destination = [Path]::ChangeExtension($Destination, $SourceExtension)
    }
    $Destination = [Path]::Combine([Path]::GetDirectoryName($Source), $Destination)

    ffmpeg -i $Source `
        -vf reverse `
        -c copy `
        $Destination

    Return $Destination
}

function Invoke-CreateTimelapse {
    param(
        [int] $FrameRate = 24,
        [ValidateRange(0, 51)] [int] $Compression = 17,
        [string] $Destination = "Timelapse.mp4",
        [int] $StartNumber = 0,
        [string] $Pattern = "FHD%d.JPG",
        [ValidateSet("1920x1080", "1280x720", "2560x1440", "854x480")][string] $Resolution = "1920x1080",
        [switch] $UseLibX265
    )[string]

    ffmpeg -r $FrameRate `
        -start_number $StartNumber `
        -i $Pattern `
        -s $Resolution `
        -crf $Compression `
        -vcodec $($UseLibX265 ? "libx265" : "libx264") `
        $Destination
}

function Rename-DashcamVideos {
    [CmdletBinding()]
    param()

    $LookUp = @{}

    Get-ChildItem *.mp4
    | Select-Object @{ Label = "Original"; Expression = { $_.Name } }, @{ Label = "Filename"; Expression = { "$($_.CreationTime.ToString("yyyy-MM-dd"))-Front" } }
    | Group-Object -Property Filename
    | Select-Object Group 
    | ForEach-Object {
        $_.Group | ForEach-Object {
            $Original = $_.Original
            $Key = $_.Filename
            If ($LookUp.ContainsKey($Key)) {
                $LookUp[$Key]++
            }
            Else {
                $LookUp.Add($Key, 1)
            }

            $Extension = [System.IO.Path]::GetExtension($Original)
            Copy-Item -Path $Original -Destination ([System.IO.Path]::ChangeExtension($("$Key-$(($LookUp[$Key]).ToString('00'))"), $Extension))
        }
    }
}

function Join-Videos {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)] [string[]]$Videos,
        [string]$Destination = "Combined.mp4"
    )[string]

    $Filelists = [Path]::ChangeExtension($Destination, ".txt")
    $Videos | ForEach-Object { "file '$_'" } | Out-File $Filelists

    try {
        ffmpeg -safe 0 `
            -f concat `
            -i $Filelists -c copy `
            $Destination
    }
    finally {
        Remove-Item $Filelists
    }

    Return $Destination
}

Export-ModuleMember Invoke-StabilizeVideo
Export-ModuleMember Invoke-ScaleVideo
Export-ModuleMember Invoke-ColorCorrectVideo
Export-ModuleMember Invoke-MuteVideo
Export-ModuleMember Invoke-ConvertVideoToGif
Export-ModuleMember Get-VideoLength
Export-ModuleMember Invoke-CutVideo
Export-ModuleMember Invoke-ReverseVideo
Export-ModuleMember Invoke-CreateTimelapse
Export-ModuleMember Rename-DashcamVideos
Export-ModuleMember Join-Videos