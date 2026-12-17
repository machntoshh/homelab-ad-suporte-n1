# ==============================================================================
# 04-setup-shares-rbac.ps1
# Cria pastas departamentais compartilhadas via SMB (Authenticated Users) e
# aplica permissoes NTFS de menor privilegio restritas por grupo de seguranca.
# Executar no DC01 como Administrador de Dominio.
# ==============================================================================

$baseDir = "C:\Shares"
$shares = @(
    @{ Nome = "Financeiro"; Grupo = "EMPRESA\GRP_Financeiro" },
    @{ Nome = "RH";         Grupo = "EMPRESA\GRP_RH" }
)

New-Item -ItemType Directory -Path $baseDir -Force | Out-Null

foreach ($item in $shares) {
    $folderPath = Join-Path $baseDir $item.Nome
    New-Item -ItemType Directory -Path $folderPath -Force | Out-Null

    if (-not (Get-SmbShare -Name $item.Nome -ErrorAction SilentlyContinue)) {
        New-SmbShare -Name $item.Nome -Path $folderPath -FullAccess "Authenticated Users"
    }

    # Desabilita heranca (convertendo permissoes atuais), remove Users e libera apenas o grupo do setor
    icacls $folderPath /inheritance:d
    icacls $folderPath /remove:g "Users"
    icacls $folderPath /grant "$($item.Grupo):(OI)(CI)M"

    Write-Host "[OK] Compartilhamento \\DC01\$($item.Nome) configurado para $($item.Grupo)" -ForegroundColor Green
}
