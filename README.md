# Home Lab Corporativo — Active Directory & Suporte Técnico N1 (Hyper-V)

> 🇧🇷 **Português** | 🇺🇸 *[English Executive Summary below](#-english-executive-summary)*

Laboratório corporativo completo construído do zero no **Microsoft Hyper-V**, simulando a infraestrutura de identidade, acessos, arquivos em rede e políticas de segurança de uma empresa real (**`empresa.local`**), com foco na rotina prática de **Analista de Suporte Técnico N1 / Service Desk** e fundamentos de **Segurança da Informação (Blue Team / SOC)**.

---

## 🎯 Objetivos do Projeto

- Implantar e administrar um **Controlador de Domínio (Active Directory + DNS)** em **Windows Server 2022** e ingressar uma estação cliente **Windows 10 Pro** em rede interna isolada.
- Estruturar **Unidades Organizacionais (OUs)** e **Grupos de Segurança (RBAC / Princípio do Menor Privilégio)** por departamento.
- Automatizar o provisionamento (*onboarding*) de usuários em lote com **PowerShell + CSV**.
- Executar e documentar chamados reais de **Suporte N1** (reset de senha, criação manual, *offboarding* preservando auditoria, desbloqueio de conta e troubleshooting de GPO).
- Configurar compartilhamentos de rede (**SMB + NTFS**) e **GPOs** corporativas (mapeamento automático de unidade e política de bloqueio contra força bruta).

---

## 🗺️ Arquitetura do Ambiente

```mermaid
flowchart LR
    subgraph HyperV["Microsoft Hyper-V — Switch Interno: LabAD (10.0.10.0/24)"]
        DC01["DC01 — Windows Server 2022<br/>IP: 10.0.10.10/24 | DNS: 127.0.0.1<br/>AD DS + DNS + File Server (SMB/NTFS) + GPO"]
        WKSTN01["WKSTN01 — Windows 10 Pro<br/>IP: 10.0.10.20/24 | DNS: 10.0.10.10<br/>Estação no Domínio empresa.local"]
    end
    WKSTN01 <-->|"LDAP / Kerberos / DNS / SMB / GPO"| DC01
```

| Máquina | Sistema Operacional | Função | IP Estático | DNS | Rede Virtual |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`DC01`** | Windows Server 2022 Standard | Domain Controller (AD DS + DNS + File Server) | `10.0.10.10/24` | `127.0.0.1` | `LabAD` (Interna) |
| **`WKSTN01`** | Windows 10 Pro | Estação de Trabalho Corporativa | `10.0.10.20/24` | `10.0.10.10` | `LabAD` (Interna) |

---

## 🛠️ Tecnologias e Competências Praticadas

- **Virtualização:** Microsoft Hyper-V (Comutador Virtual Interno, Geração 2, Pontos de Verificação).
- **Identidade e Acessos:** Active Directory Domain Services (AD DS), DNS integrado, OUs, Grupos de Segurança (RBAC), `dsa.msc` (ADUC).
- **Políticas Corporativas:** Group Policy Management (`gpmc.msc`), mapeamento automático de unidade (`Drive Maps`), *Account Lockout Policy*, `gpupdate /force`.
- **Arquivos e Permissões:** Compartilhamento SMB (`Authenticated Users`) + controle fino via permissões **NTFS** (herança desabilitada + acesso restrito por grupo).
- **Automação:** Scripts em **PowerShell** para provisionamento de domínio, ingresso de estação, criação em lote via CSV e configuração de pastas/ACLs (`icacls`).

---

## 📸 Evidências Práticas (Passo a Passo)

### 1. Domínio `empresa.local` Ativo no `DC01`
Servidor Windows Server 2022 promovido a Controlador de Domínio com DNS integrado (`Sign in to: EMPRESA`) e estação `WKSTN01` ingressada ao domínio.

![Domínio EMPRESA ativo no DC01](images/01-dominio-empresa-ativo.jpg)

---

### 2. Estrutura de OUs, Grupos (RBAC) e Onboarding em Lote via PowerShell + CSV
Criação automatizada da árvore `Empresa → TI / RH / Financeiro`, grupos de segurança (`GRP_TI`, `GRP_RH`, `GRP_Financeiro`) e importação de colaboradores via [`scripts/03-onboarding-ad-csv.ps1`](scripts/03-onboarding-ad-csv.ps1) com troca obrigatória de senha no primeiro logon.

![Estrutura de OUs criada no ADUC](images/02-estrutura-ous-aduc.png)

---

### 3. Rotina de Chamados N1 no Active Directory (`dsa.msc`)

Os chamados completos (sintoma, procedimento, boas práticas e validação) estão detalhados em **[`docs/CHAMADOS_N1.md`](docs/CHAMADOS_N1.md)**:

- **INC-001 — Reset de Senha (RH):** redefinição de senha do usuário `carlos.souza` exigindo alteração obrigatória no próximo login (garantindo que o suporte nunca conhece a senha final do colaborador).

![Reset de senha de usuário do RH](images/03-chamado-reset-senha-rh.png)

- **REQ-002 — Criação Manual de Usuário + Atribuição de Grupo (TI):** provisionamento da analista `julia.costa` na OU `TI` com inclusão no grupo `GRP_TI` (RBAC).

![Novo usuário criado na OU TI](images/04-chamado-novo-usuario-ti.png)

- **REQ-003 — Offboarding / Desligamento (Financeiro):** desativação (`Disable Account`) da conta `pedro.alves` sem exclusão, seguindo boas práticas de auditoria e retenção de logs/arquivos.

![Conta desativada em processo de offboarding](images/05-chamado-offboarding-financeiro.png)

---

### 4. Controle de Acesso a Pastas de Rede (SMB + NTFS / Menor Privilégio)
Pastas `\\DC01\Financeiro` e `\\DC01\RH` configuradas com compartilhamento `Authenticated Users` e restrição efetiva via **NTFS** (herança desabilitada, grupo `Users` removido e permissão `Modify` apenas para o grupo do respectivo setor).

**Validação na `WKSTN01` logada como `EMPRESA\ana.silva` (`GRP_Financeiro`):**
- Acesso liberado com escrita em `\\DC01\Financeiro`:

![Acesso liberado na pasta compartilhada do Financeiro](images/06-pasta-compartilhada-financeiro.png)

- **Acesso Negado** ao tentar abrir `\\DC01\RH` (comprovando isolamento por grupo):

![Acesso negado na pasta do RH comprovando RBAC](images/07-acesso-negado-rh-rbac.png)

---

### 5. Políticas de Grupo (GPO) + Troubleshooting Real

- **GPO `GPO_Mapear_Financeiro`:** vinculada à OU `Financeiro`, montando automaticamente o disco **`Financeiro (F:)`** no logon da estação cliente após `gpupdate /force`.

![Unidade F mapeada automaticamente por GPO](images/08-gpo-disco-f-mapeado.png)

- **GPO `Account Lockout Policy` (Default Domain Policy):** configurada para bloquear contas após **3 tentativas incorretas de senha** por 30 minutos (mitigação básica contra força bruta / *password spraying*, gerando o **Event ID 4740** no Domain Controller).
  - *Troubleshooting realizado:* inicialmente o bloqueio não disparou na `WKSTN01` porque o `gpupdate /force` havia sido rodado apenas na estação cliente; após atualizar e validar a política diretamente no **`DC01`** (`gpupdate /force` + `Get-ADDefaultDomainPasswordPolicy`), o bloqueio passou a atuar imediatamente e a conta foi desbloqueada via `Unlock account` no ADUC.

![Conta bloqueada após 3 tentativas incorretas](images/09-gpo-conta-bloqueada-3-tentativas.png)

---

## 📂 Estrutura do Repositório

```text
homelab-ad-suporte-n1/
├── README.md                              # Documentação principal (PT-BR + EN)
├── docs/
│   └── CHAMADOS_N1.md                     # Registro estruturado dos 6 chamados simulados
├── scripts/
│   ├── 01-setup-dc01.ps1                  # IP fixo, DNS, hostname e promoção AD DS
│   ├── 02-join-wkstn01.ps1                # Configuração de rede e ingresso no domínio
│   ├── 03-onboarding-ad-csv.ps1           # Criação de OUs, grupos e usuários via CSV
│   ├── 04-setup-shares-rbac.ps1           # Compartilhamento SMB e ACLs NTFS
│   └── funcionarios.csv                   # Base de colaboradores para onboarding
└── images/                                # Prints reais de validação do laboratório
```

---

## 🇺🇸 English Executive Summary

**Corporate Active Directory & IT Support L1 Home Lab (Microsoft Hyper-V)**

This project simulates a production-style corporate Windows environment (`empresa.local`) built from scratch in **Microsoft Hyper-V** to practice and document core **IT Support / Service Desk L1** operations and **Information Security (Blue Team)** fundamentals.

### Key Highlights
- **Infrastructure:** Built an isolated virtual network (`LabAD`, `10.0.10.0/24`) hosting a **Windows Server 2022 Domain Controller (`DC01`)** with integrated DNS and a domain-joined **Windows 10 Pro workstation (`WKSTN01`)**.
- **Identity & Access Management (RBAC):** Structured departmental OUs (`TI`, `RH`, `Financeiro`), Security Groups (`GRP_*`), and automated bulk user onboarding with **PowerShell + CSV** enforcing password change at first logon.
- **L1 Support Operations:** Executed and documented real Service Desk tickets including password resets, manual account provisioning, audit-safe offboarding (account disablement instead of deletion), and account unlock procedures.
- **File Server Security (SMB + NTFS):** Configured network shares following Microsoft best practices (`Authenticated Users` at share level + least-privilege NTFS permissions by security group), verified with positive (`Financeiro`) and negative (`RH` — Access Denied) tests.
- **Group Policy (GPO) & Troubleshooting:** Deployed automated network drive mapping (`F:`) via GPO and domain-wide **Account Lockout Policy** (3 invalid attempts threshold) to mitigate brute-force attempts, troubleshooting policy refresh behavior on the Domain Controller (`gpupdate /force` + `Get-ADDefaultDomainPasswordPolicy`).

---

## 👤 Autor

**Eric Marques Gomes** — Bacharel em Ciência da Computação | Suporte Técnico N1 / Operações de TI & Segurança da Informação  
- GitHub: [github.com/machntoshh](https://github.com/machntoshh)  
- LinkedIn: [linkedin.com/in/eric-marques-gomes-1205381bb](https://www.linkedin.com/in/eric-marques-gomes-1205381bb)
