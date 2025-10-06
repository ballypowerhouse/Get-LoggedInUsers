Powershell cmdlet that returns users from a remote Windows system. Regex is utilized in matching for more precise returns.


Get-LoggedInUsers -Server <string> -Creddentials <System.Management.Automation.PSCredential>


Get-LoggedInUsers -Server mysrv01 -Credentials Get-Credential
