# 📋 Registro de Chamados Simulados — Suporte Técnico N1 (Active Directory)

Documentação das requisições e incidentes resolvidos no laboratório **`empresa.local`**, estruturada no padrão de **Service Desk / ITIL** (classificação, diagnóstico, ação executada, evidência e boa prática aplicada).

---

## 1. `REQ-001` — Onboarding em Lote de Colaboradores (PowerShell + CSV)
- **Tipo:** Requisição de Serviço | **Prioridade:** Normal
- **Solicitação:** Estruturar setores (`TI`, `RH`, `Financeiro`), grupos de permissão e criar contas iniciais para 4 colaboradores a partir da planilha enviada pelo RH.
- **Ação executada:**
  - Execução do script [`scripts/03-onboarding-ad-csv.ps1`](../scripts/03-onboarding-ad-csv.ps1) lendo [`scripts/funcionarios.csv`](../scripts/funcionarios.csv).
  - Criação das OUs dentro de `OU=Empresa,DC=empresa,DC=local`, grupos de segurança `GRP_TI`, `GRP_RH`, `GRP_Financeiro` e contas com flag `ChangePasswordAtLogon = $true`.
- **Validação:** Login bem-sucedido de `EMPRESA\ana.silva` na `WKSTN01` com troca obrigatória de senha no primeiro acesso.
- **Evidência:** `images/02-estrutura-ous-aduc.png`

---

## 2. `INC-001` — Reset de Senha de Colaborador (RH)
- **Tipo:** Incidente | **Prioridade:** Alta *(usuário impedido de trabalhar)*
- **Relato do usuário:** *"Esqueci minha senha de rede e não consigo acessar minha estação."* (`carlos.souza` — RH)
- **Ação executada:**
  - Acesso ao **Active Directory Users and Computers (`dsa.msc`)** → `Empresa → RH → Carlos Souza`.
  - `Reset Password...` definindo senha temporária e mantendo marcada a opção **`User must change password at next logon`**.
- **Boa prática aplicada:** O suporte nunca permanece conhecendo a senha definitiva do usuário final.
- **Evidência:** `images/03-chamado-reset-senha-rh.png`

---

## 3. `REQ-002` — Criação Manual de Conta e Permissão por Grupo (TI)
- **Tipo:** Requisição de Serviço | **Prioridade:** Normal
- **Solicitação:** Criar acesso corporativo para a nova analista de TI (`julia.costa`) com permissões do departamento.
- **Ação executada:**
  - Criação manual via ADUC em `Empresa → TI → New → User`.
  - Inclusão da conta no grupo de segurança **`GRP_TI`** pela aba `Member Of`.
- **Boa prática aplicada:** Controle de acesso baseado em papéis (**RBAC**): permissões sempre atribuídas a grupos, nunca diretamente ao usuário.
- **Evidência:** `images/04-chamado-novo-usuario-ti.png`

---

## 4. `REQ-003` — Offboarding / Desligamento de Colaborador (Financeiro)
- **Tipo:** Requisição de Serviço (Segurança / Acessos) | **Prioridade:** Alta
- **Solicitação:** Revogar imediatamente o acesso corporativo do estagiário desligado `pedro.alves` (Financeiro).
- **Ação executada:**
  - Em `Empresa → Financeiro → Pedro Alves` → **`Disable Account`**.
- **Boa prática aplicada:** Nunca excluir (`Delete`) contas de desligados no primeiro momento — a desativação bloqueia imediatamente o logon, preserva o SID para auditoria/logs, mantém histórico de arquivos/e-mails e impede recriação indevida do mesmo login.
- **Evidência:** `images/05-chamado-offboarding-financeiro.png`

---

## 5. `REQ-004` — Compartilhamento Seguro de Pastas por Setor (SMB + NTFS) e Mapeamento Automático (GPO)
- **Tipo:** Requisição de Serviço | **Prioridade:** Normal
- **Solicitação:** Disponibilizar pastas departamentais (`Financeiro` e `RH`) garantindo isolamento entre setores e mapeamento automático da unidade **`F:`** para o time Financeiro.
- **Ação executada:**
  - Criação de `C:\Shares\Financeiro` e `C:\Shares\RH` no `DC01` com Share liberado para `Authenticated Users` e controle efetivo via **NTFS** (herança desabilitada, remoção de `Users` e concessão de `Modify` apenas para `GRP_Financeiro` e `GRP_RH`, respectivamente).
  - Criação da GPO **`GPO_Mapear_Financeiro`** em `gpmc.msc` (vinculada à OU `Financeiro`) via `User Configuration → Preferences → Windows Settings → Drive Maps` mapeando `\\DC01\Financeiro` em **`F:`**.
  - Execução de `gpupdate /force` na `WKSTN01`.
- **Validação:** Logado como `ana.silva` (`GRP_Financeiro`), o disco `F:` montou automaticamente com escrita liberada em `Financeiro` e **Acesso Negado** confirmado ao tentar acessar `\\DC01\RH`.
- **Evidências:** `images/06-pasta-compartilhada-financeiro.png`, `images/07-acesso-negado-rh-rbac.png`, `images/08-gpo-disco-f-mapeado.png`

---

## 6. `INC-002` — Conta Bloqueada por Tentativas Incorretas (Account Lockout Policy + Troubleshooting)
- **Tipo:** Incidente | **Prioridade:** Alta
- **Cenário:** Implementação de política de bloqueio após 3 tentativas inválidas (`Default Domain Policy → Account Lockout Policy`) e atendimento ao incidente de bloqueio de conta da usuária `ana.silva`.
- **Troubleshooting durante a implantação:**
  - *Sintoma:* Mesmo após configurar a política e rodar `gpupdate /force` na `WKSTN01`, o usuário ainda conseguia errar a senha ilimitadamente.
  - *Causa raiz:* Políticas de senha e bloqueio do domínio são avaliadas diretamente pelo **Domain Controller (`DC01`)**, que ainda não havia atualizado sua política local.
  - *Resolução:* Execução de `gpupdate /force` e validação com `Get-ADDefaultDomainPasswordPolicy` diretamente no **`DC01`**, ativando o bloqueio imediato na 4ª tentativa.
- **Resolução do chamado do usuário:** Desbloqueio via ADUC (`Ana Silva → Properties → Account → Unlock account`), restabelecendo o acesso em segundos.
- **Ponte para Segurança (SOC):** Eventos de bloqueio geram o **Windows Event ID `4740`** no Domain Controller, fundamental para detecção de tentativas de *brute force* ou *password spraying*.
- **Evidência:** `images/09-gpo-conta-bloqueada-3-tentativas.png`
