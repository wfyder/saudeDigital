# GUIA PRÁTICO: INFRAESTRUTURA E VIRTUALIZAÇÃO (ORACLE VM VIRTUALBOX + MYSQL/MARIADB + WORKBENCH/DBEAVER)

Este guia cobre passo a passo o **Item 2.3 do Edital A3**, garantindo que a equipe configure e demonstre com segurança o **MariaDB ou MySQL** dentro do **Oracle VM VirtualBox**, conectado ao **MySQL Workbench / DBeaver** e à aplicação **Python/Streamlit** na máquina hospedeira (Windows).

---

## PASSO 1: CONFIGURAÇÃO DE REDE DA MÁQUINA VIRTUAL NO VIRTUALBOX

Você pode escolher **qualquer uma das duas opções abaixo** no Oracle VM VirtualBox (a **Opção A — NAT com Redirecionamento de Portas** é a mais simples e funciona em qualquer Wi-Fi de universidade):

### Opção A (Recomendada para apresentar na banca): NAT + Redirecionamento de Porta 3306
1. No **Oracle VM VirtualBox**, selecione sua Máquina Virtual Linux (Ubuntu Server / Debian) e acesse **Configurações (Settings) $\rightarrow$ Rede (Network)**.
2. No **Adaptador 1**, mantenha **Conectado a: NAT**.
3. Expanda **Avançado (Advanced)** e clique em **Redirecionamento de Portas (Port Forwarding)**.
4. Adicione uma nova regra clicando no ícone `+`:
   - **Nome:** `MySQL_Prontuario_A3`
   - **Protocolo:** `TCP`
   - **IP do Hospedeiro (Host IP):** `127.0.0.1`
   - **Porta do Hospedeiro (Host Port):** `3306`
   - **IP do Convidado (Guest IP):** *(deixe em branco)*
   - **Porta do Convidado (Guest Port):** `3306`
5. Clique em **OK**. Com isso, no Windows (Workbench, DBeaver e Streamlit), basta conectar em `127.0.0.1` na porta `3306`!

### Opção B: Placa em Modo Bridge (ou Host-Only)
1. Em **Configurações $\rightarrow$ Rede**, altere para **Placa em modo Bridge (Bridged Adapter)** ou habilite o **Adaptador 2 como Rede Exclusiva de Hospedeiro (Host-Only Adapter)**.
2. Dentro do terminal da VM Linux, descubra o IP da máquina virtual com:
   ```bash
   ip -4 addr show
   ```

---

## PASSO 2: INSTALAÇÃO E CONFIGURAÇÃO DO MARIADB / MYSQL NA VM LINUX

Dentro do terminal da Máquina Virtual (Ubuntu/Debian), execute:

```bash
# 1. Atualizar pacotes e instalar o MariaDB Server (ou mysql-server)
sudo apt update
sudo apt install -y mariadb-server mariadb-client

# 2. Iniciar e habilitar o serviço no boot da VM
sudo systemctl enable --now mariadb
sudo systemctl status mariadb
```

### Liberar Conexão Externa (`bind-address = 0.0.0.0`)
Para permitir que o MySQL Workbench/DBeaver e o Python/Streamlit conectem ao banco da VM:

```bash
# No MariaDB (Ubuntu/Debian):
sudo sed -i 's/127.0.0.1/0.0.0.0/g' /etc/mysql/mariadb.conf.d/50-server.cnf

# (Caso esteja usando MySQL Server oficial):
# sudo sed -i 's/127.0.0.1/0.0.0.0/g' /etc/mysql/mysql.conf.d/mysqld.cnf

# Reiniciar o SGBD para aplicar
sudo systemctl restart mariadb
```

---

## PASSO 3: CRIAR USUÁRIO REMOTO PARA O WORKBENCH E APLICAÇÃO PYTHON

No terminal da VM Linux, acesse o console do banco (`sudo mysql`) e execute:

```sql
-- Cria usuário administrativo remoto acessível pela máquina hospedeira ('%')
CREATE USER IF NOT EXISTS 'root'@'%' IDENTIFIED BY 'root';
GRANT ALL PRIVILEGES ON *.* TO 'root'@'%' WITH GRANT OPTION;

-- Cria também usuário dedicado do sistema de Prontuários em Campo
CREATE USER IF NOT EXISTS 'pep_app'@'%' IDENTIFIED BY 'SaudeDigital@2026';
GRANT ALL PRIVILEGES ON saudedigital_prontuario.* TO 'pep_app'@'%';

FLUSH PRIVILEGES;
EXIT;
```

Se o firewall `ufw` estiver ativo na VM, libere a porta `3306`:
```bash
sudo ufw allow 3306/tcp
```

---

## PASSO 4: CONECTAR PELO MYSQL WORKBENCH OU DBEAVER (NO WINDOWS)

1. Abra o **MySQL Workbench** (ou **DBeaver**) no Windows.
2. Crie uma nova conexão (`+`):
   - **Connection Name:** `VM_VirtualBox_SaudeDigital_Prontuario`
   - **Hostname:** `127.0.0.1` *(se usou NAT Port Forwarding)* ou o IP da VM *(se usou Bridge/Host-Only)*
   - **Port:** `3306`
   - **Username:** `root` *(ou `pep_app`)*
   - **Password:** `root` *(ou `SaudeDigital@2026`)*
3. Clique em **Test Connection** $\rightarrow$ **OK**.
4. Abra o script `sql/pacote_completo_prontuario.sql` e execute-o para criar o banco **`saudedigital_prontuario`**, as **8 tabelas em 3FN**, a massa de testes e as **6 consultas estratégicas DQL**.
5. **Inspeção Visual do Esquema Físico (Item 2.3):**
   - No **MySQL Workbench**: menu **Database $\rightarrow$ Reverse Engineer...**, selecione o schema `saudedigital_prontuario` para exibir o diagrama físico gerado diretamente do banco da VM.
   - No **DBeaver**: expanda `saudedigital_prontuario -> Tables` e abra a aba **ER Diagram**.
