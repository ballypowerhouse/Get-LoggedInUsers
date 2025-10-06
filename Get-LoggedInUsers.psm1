Function Get-LoggedInUsers {
    param(
        [parameter(Mandatory=$true)]
        [string]$Server,
        [parameter(Mandatory=$true)]
        [pscredential]$Credentials
    )

    <#
        .DESCRIPTION
        Powershell cmdlet that returns users from a remote Windows system. Regex is utilized in matching for more precise returns.

        .EXAMPLE
        Get-LoggedInUsers -Server <string> -Creddentials <System.Management.Automation.PSCredential>
        Get-LoggedInUsers -Server mysrv01 -Credentials Get-Credential
    #>

    try {$users = invoke-command -ComputerName $Server -Credential $Credentials -command {quser 2>&1 | % {$_.split("`n")}} -ErrorAction stop}
    catch{Write-Host "No users logged in"}

    $UsersPattern = "^\s*(?<Username>\w+)\s+(?<SessionName>[\w\-#\.]+)?\s+(?<SessionID>\d+)\s+(?<State>\w+)\s+(?<IdleTime>[\d\.\w\+:]+)\s+(?<LogonTime>(?:\d{1,2}/){2}\d{4}\s\d{1,2}:\d{2}\s\w{2})"
    $IdletimePattern = "(?<Days>\d+\+)?(?:\+)?(?<Hours>\d+:)?(?<Minutes>\d+$)?"
    $LoggedinUsers = @()

    if ($users) {
        ForEach ($Line in $users) {
            $UserMatches = select-string -InputObject $Line -Pattern $UsersPattern -AllMatches

            if ($UserMatches) {

                #Process IdleTime
                $IdleTime = $UserMatches.matches | % {$_.groups['IdleTime'].value}
                if ($IdleTime -ne '.') {
                    $MatchedTime = $idletime | select-string -Pattern $IdletimePattern | select -exp matches

                    #Set New-Timespan values
                    $PSDefaultParameterValues = @{
                        'New-Timespan:Days' = {
                            if ($MatchedTime.groups['Days'].value) {
                                $MatchedTime.groups['Days'].value -replace ":|\+",$null
                            }
                            else {0}
                        }
                        'New-Timespan:Hours' = {
                            if ($MatchedTime.groups['Hours'].value) {
                                $MatchedTime.groups['Hours'].value -replace ":|\+",$null
                            }
                            else {0}
                        }
                        'New-Timespan:Minutes' = {
                            if ($MatchedTime.groups['Minutes'].value) {
                                $MatchedTime.groups['Minutes'].value
                            }
                            else {0}
                        }
                    }

                    #Create New-Timespan
                    $NewIdleTime = New-TimeSpan
                }
                else {$NewIdleTime = '.'}

                #Add regex matches to $LoggedinUsers
                $LoggedinUsers += $UserMatches.matches | % {
                    [pscustomobject]@{
                        Username = $_.groups['Username'].value
                        SessionName = $_.groups['SessionName'].value
                        SessionID = $_.groups['SessionID'].value
                        State = $_.groups['State'].value
                        IdleTime = $NewIdleTime
                        LoginTime = Get-Date $_.groups['LogonTime'].value
                        Hostname = $Server
                    }
                }
            }
        }
    }

    return $LoggedinUsers
}