using namespace System.Net

function Set-DnsToPiHole {
    param (
        [IPAddress[]] $Dnses = ("192.168.1.2", "1.1.1.1", "1.0.0.1") 
    )

    Get-DnsClientServerAddress 
        | ForEach-Object { 
            Set-DnsClientServerAddress -InterfaceAlias $_.InterfaceAlias -ServerAddresses $Dnses
        }

    Set-DnsClientGlobalSetting -SuffixSearchList @("")

    Clear-DnsClientCache
}

function Set-LocalNetworkRoutes {
    param (
        [Int32] $UpTo = 64
    )
    (2..$UpTo) | ForEach-Object { 
        New-NetRoute 192.168.1.$_/32 -AddressFamily IPv4 -InterfaceAlias "Ethernet" -NextHop 192.168.1.1
    }
}

Export-ModuleMember Set-DnsToPiHole
Export-ModuleMember Set-LocalNetworkRoutes
