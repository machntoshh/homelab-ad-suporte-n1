# ==============================================================================
# 03-onboarding-ad-csv.ps1
# Cria estrutura de OUs por departamento, grupos de seguranca (RBAC) e importa
# usuarios em lote a partir de um arquivo CSV com troca obrigatoria de senha.
# Executar no DC01 como Administrador de Dominio.
# ==============================================================================

param(
    [string]$CsvPath = ".\funcionarios.csv",
    [string]$InitialPassword = "Trocar@123"
)

Import-Module ActiveDirectory

$rootPath = "DC=empresa,DC=local"
$empresaOU = "OU=Empresa,$rootPath"

# Cria OU raiz da empresa caso nao exista
if (-not (Get-ADOrganizationalUnit -Filter "Name -eq 'Empresa'" -ErrorAction SilentlyContinue)) {
    New-ADOrganizationalUnit -Name "Empresa" -Path $rootPath -ProtectedFromAccidentalDeletion $false
}

# Cria OUs departamentais e grupos de seguranca (RBAC)
$setores = @("TI", "RH", "Financeiro")
foreach ($setor in $setores) {
    $ouPath = "OU=$setor,$empresaOU"
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$setor'" -SearchBase $empresaOU -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $setor -Path $empresaOU -ProtectedFromAccidentalDeletion $false
    }
    if (-not (Get-ADGroup -Filter "Name -eq 'GRP_$setor'" -ErrorAction SilentlyContinue)) {
        New-ADGroup -Name "GRP_$setor" -GroupScope Global -GroupCategory Security -Path $ouPath
    }
}

# Importa usuarios do CSV e adiciona ao respectivo grupo departamental
$securePassword = ConvertTo-SecureString $InitialPassword -AsPlainText -Force

Import-Csv -Path $CsvPath | ForEach-Object {
    $ouDestino = "OU=$($_.Setor),$empresaOU"
    $grupoDestino = "GRP_$($_.Setor)"

    if (-not (Get-ADUser -Filter "SamAccountName -eq '$($_.Usuario)'" -ErrorAction SilentlyContinue)) {
        New-ADUser `
            -Name "$($_.Nome) $($_.Sobrenome)" `
            -GivenName $_.Nome `
            -Surname $_.Sobrenome `
            -SamAccountName $_.Usuario `
            -UserPrincipalName "$($_.Usuario)@empresa.local" `
            -Title $_.Cargo `
            -Department $_.Setor `
            -Path $ouDestino `
            -AccountPassword $securePassword `
            -ChangePasswordAtLogon $true `
            -Enabled $true

        Add-ADGroupMember -Identity $grupoDestino -Members $_.Usuario
        Write-Host "[OK] Usuario criado e adicionado ao grupo ${grupoDestino}: $($_.Usuario)" -ForegroundColor Green
    } else {
        Write-Host "[SKIP] Usuario ja existe: $($_.Usuario)" -ForegroundColor Yellow
    }
}
