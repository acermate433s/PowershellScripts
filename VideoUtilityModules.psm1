function Invoke-Stabilize {
    param(
        [Parameter(Mandatory=$true)] [string] $Source,
        [string] $Destination = "",
        [int] $StepSize = 32,
        [int] $Shakiness = 10,
        [int] $Accuracy = 15
    )

    $TransformFile = "$([System.IO.Path]::GetFileNameWithoutExtension($Source)).trf"
    ffmpeg -i $Source -vf vidstabdetect=stepsize=$($StepSize):shakiness=$($Shakiness):accuracy=$($Accuracy):result=$TransformFile -f null -

    $SourceExtension = [System.IO.Path]::GetExtension($Source)
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([System.IO.Path]::GetFileNameWithoutExtension($Source))_stabilized$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([System.IO.Path]::GetExtension($Destination))) {
        $Destination = [System.IO.Path]::ChangeExtension($Destination, $SourceExtension)
    }
    ffmpeg -threads 4 -i $Source -vf vidstabtransform=input=$($TransformFile):zoom=0:smoothing=10,unsharp=5:5:0.8:3:3:0.4 -vcodec libx264 -tune film -acodec copy -preset slow $Destination

    Remove-Item $TransformFile
}

function Invoke-Scale {
    param (
        [Parameter(Mandatory=$true)] [string] $Source,
        [string] $Destination = "",
        [int] $Scale = 720,
        [int] $ConstantRateFactor = 24
    )

    $SourceExtension = [System.IO.Path]::GetExtension($Source)
    if ([String]::IsNullOrEmpty($Destination)) {
        $Destination = "$([System.IO.Path]::GetFileNameWithoutExtension($Source))_$($Scale)$($SourceExtension)"
    }
    if ([String]::IsNullOrEmpty([System.IO.Path]::GetExtension($Destination))) {
        $Destination = [System.IO.Path]::ChangeExtension($Destination, $SourceExtension)
    }

    ffmpeg -y -threads 4 -i $Source -vf scale=$($Scale):-1 -vcodec libx265 -acodec copy -preset slow -crf $ConstantRateFactor $Destination
}

Export-ModuleMember Invoke-Stabilize 
Export-ModuleMember Invoke-Scale