# ==============================================================================
# 02-join-wkstn01.ps1
# Configura IP estatico na estacao cliente, aponta o DNS para o DC01 (10.0.10.10),
# valida a resolucao DNS do dominio e ingressa a WKSTN01 em "empresa.local".
# Executar no Windows 10 Pro como Administrador.
# ==============================================================================

$nic = (Get-NetAdapter | Select-Object -First 1).InterfaceAlias
New-NetIPAddress -InterfaceAlias $nic -IPAddress 10.0.10.20 -PrefixLength 24
Set-DnsClientServerAddress -InterfaceAlias $nic -ServerAddresses 10.0.10.10

# Valida resolucao DNS antes de ingressar no dominio
Resolve-DnsName empresa.local

# Ingressa a estacao no dominio e reinicia automaticamente
Add-Computer -DomainName "empresa.local" -Credential "EMPRESA\Administrator" -Restart -Force
