# ==============================================================================
# 01-setup-dc01.ps1
# Configura IP estatico, DNS, renomeia o servidor para DC01 e promove para
# Controlador de Dominio (Active Directory + DNS) da floresta "empresa.local".
# Executar no Windows Server 2022 como Administrador.
# ==============================================================================

# --- ETAPA 1: Rede e Hostname (reinicia o servidor) ---
$nic = (Get-NetAdapter | Select-Object -First 1).InterfaceAlias
New-NetIPAddress -InterfaceAlias $nic -IPAddress 10.0.10.10 -PrefixLength 24
Set-DnsClientServerAddress -InterfaceAlias $nic -ServerAddresses 127.0.0.1
Rename-Computer -NewName "DC01" -Restart

# --- ETAPA 2: Apos reiniciar, instalar AD DS e promover para DC ---
<#
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

$dsrmPassword = ConvertTo-SecureString "Lab@2026" -AsPlainText -Force
Install-ADDSForest `
    -DomainName "empresa.local" `
    -DomainNetbiosName "EMPRESA" `
    -InstallDns:$true `
    -SafeModeAdministratorPassword $dsrmPassword `
    -Force
#>
