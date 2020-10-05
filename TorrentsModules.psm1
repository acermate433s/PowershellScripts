using namespace System.IO

function Rename-Torrents {
    param (
        [string]$Path = "\\SHARE\Public\downloads\torrents"
    )

    $Extensions = @(".mp4", ".srt", ".mkv", ".mov")

    Get-ChildItem -Directory $Path
        | Where-Object { $_.Name -match ".+ \(\d{4}\)" }
        | ForEach-Object { 
            $Title = $Matches[0]
            $_.GetFiles() 
                | Where-Object { $_.Extension -in $Extensions }
                | ForEach-Object {
                    $Extension = [Path]::GetExtension($_.FullName)
                    Write-Progress -Activity "Renaming $([Path]::GetFileName($_)) to $($Title)$($Extension)"
                    Rename-Item -Path $_ -NewName "$($Title)$($Extension)"
                }
            Rename-Item -Path $_ -NewName $Title
            Write-Progress -Activity "Renaming $([Path]::GetFileName($_)) to $Title"
        }
}

Export-ModuleMember Rename-Torrents