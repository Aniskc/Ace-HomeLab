<#
.SYNOPSIS
    Creates the Ace HomeLab test users in their department OUs.

.DESCRIPTION
    Run on ACE-DC01 in PowerShell as Administrator. The OUs must exist first:
      Ace-Corporation > Departments > IT-Admin, Human-Resources, Finance, Sales

    This is the script used in the lab, with one change for publishing:
    the original stored the user password in the script. This version asks
    for it when you run it, so no password is kept in the repository.

    Note: in the lab, the scripted users could not sign in afterwards and
    their passwords were reset in Active Directory Users and Computers
    (dsa.msc). If that happens, right-click the user > Reset Password and
    untick "User must change password at next logon".

    Tip: if you paste this into a PowerShell window and see ">>", press
    Enter until the normal prompt returns. That runs the block.
#>

# Target path for users
$OUPath = "OU=Departments,OU=Ace-Corporation,DC=ace,DC=local"

# Test users
$Users = @(
    [PSCustomObject]@{First="John";  Last="Doe";      User="jdoe";      Dept="IT-Admin";        Title="SysAdmin"}
    [PSCustomObject]@{First="Jane";  Last="Smith";    User="jsmith";    Dept="Human-Resources"; Title="HR Manager"}
    [PSCustomObject]@{First="Bob";   Last="Johnson";  User="bjohnson";  Dept="Finance";         Title="Accountant"}
    [PSCustomObject]@{First="Alice"; Last="Williams"; User="awilliams"; Dept="Sales";           Title="Sales Executive"}
)

# Asked at run time instead of being stored in the script
$Password = Read-Host -AsSecureString "Password for the new lab users"

foreach ($U in $Users) {
    $TargetOU = "OU=$($U.Dept),$OUPath"

    New-ADUser -Name "$($U.First) $($U.Last)" `
               -GivenName $U.First `
               -Surname $U.Last `
               -SamAccountName $U.User `
               -UserPrincipalName "$($U.User)@ace.local" `
               -Path $TargetOU `
               -AccountPassword $Password `
               -ChangePasswordAtLogon $false `
               -Enabled $true `
               -Description "$($U.Title) in $($U.Dept)"

    Write-Host "Successfully provisioned user: $($U.User) inside $TargetOU" -ForegroundColor Green
}
