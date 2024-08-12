$Global:NugetPackagesPath = [System.IO.Path]::Combine($(Get-ChildItem Env:Temp).Value, "TagLibSharp")
$Global:TagLibSharpPath = [System.IO.Path]::Combine($NugetPackagesPath, "TagLibSharp.2.3.0", "lib", "net462", "TagLibSharp.dll")

function Install-TagLibSharp {
    Install-Package TagLibSharp -ProviderName NuGet -Scope CurrentUser -Destination $NugetPackagesPath -Confirm:$false

    return [System.Reflection.Assembly]::LoadFrom($TagLibSharpPath)    
}

function Test-TagLib {
    try {
        [System.Reflection.Assembly]::GetAssembly([TagLib.Tag]) | Out-Null
        return $true
    } 
    catch {
        return $false
    }
}

function Get-Mp3Tags {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, Position = 0)] [string] $Fullname
    )

    begin {
        if ($false -eq $(Test-TagLib)) {
            Install-TagLibSharp
        }
        else {            
            Write-Verbose 'TagLibSharp assembly loaded.'
        }
    }

    process {
        try {
            return ([TagLib.File]::Create($Fullname)).Tag
        }
        catch {
            Write-Error "Error reading MP3 tag of '$Fullname'"
            throw
        }
    }

    end {
    }
}

Export-ModuleMember Install-TagLibSharp 
Export-ModuleMember Test-TagLib
Export-ModuleMember Get-Mp3Tags