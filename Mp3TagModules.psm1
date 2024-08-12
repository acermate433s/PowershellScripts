function Install-TagLibSharp {
    $NugetPackagesPath = [System.IO.Path]::Combine($(Get-ChildItem Env:Temp).Value, "TagLibSharp")
    Install-Package TagLibSharp -ProviderName NuGet -Scope CurrentUser -Destination $NugetPackagesPath -Confirm:$false
    $TagLibDllPath = [System.IO.Path]::Combine($NugetPackagesPath, "TagLibSharp.2.3.0", "lib", "net462", "TagLibSharp.dll")

    return [System.Reflection.Assembly]::LoadFrom($TagLibDllPath)    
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

Export-ModuleMember Install-TagLibSharp 
Export-ModuleMember Test-TagLib