# Monitoramento SIEM com Wazuh

Prática de **security operations** montada em Windows 11 Pro com WSL2 (Ubuntu 24.04.3 LTS) e Wazuh **4.14.10** em implantação *single-node* via Docker Compose. O objetivo foi centralizar os logs de autenticação SSH de uma máquina monitorada, gerar eventos controlados e analisar os alertas no Dashboard.

## 🏗️ Arquitetura da Prática

```text
Windows 11 Pro (Docker Desktop / WSL2)
├── wazuh.manager    → recebe eventos do agente (1514/1515) e aplica regras
├── wazuh.indexer    → OpenSearch, exposto na porta 9201 do host
├── wazuh.dashboard  → interface web em https://localhost:443
└── Ubuntu 24.04 (WSL2)
    ├── wazuh-agent "linux-lab" (ID 001, status Active)
    └── OpenSSH Server → /var/log/auth.log
```

A porta **9201** foi usada no host porque a porta 9200 já estava ocupada por outro serviço Elasticsearch.

## 🧰 Pré-requisitos

- Docker Desktop com backend WSL2 e 4 a 8 GB de RAM para o indexer.
- Ubuntu 24.04 em WSL2 com `openssh-server` e `wazuh-agent` 4.14.10.
- Espaço em disco: o stack Wazuh ocupa alguns GB de imagens e volumes. O `docker_data.vhdx` do Docker Desktop **cresce e não encolhe sozinho** ao remover containers.

## 🚀 Como reproduzir

Antes de subir o stack, prepare as credenciais locais. O repositório versiona apenas os modelos (`.env.example` e `wazuh.yml.example`); os arquivos reais ficam ignorados pelo Git:

```bash
cp .env.example .env
cp docker/config/wazuh_dashboard/wazuh.yml.example docker/config/wazuh_dashboard/wazuh.yml
```

Preencha o `.env` com as credenciais de demonstração do Wazuh e use os mesmos valores de `API_USERNAME` e `API_PASSWORD` no `wazuh.yml`. Não use credenciais reais.

```bash
# 1) Gerar certificados dos componentes
docker compose -f docker/generate-indexer-certs.yml run --rm generator

# 2) Subir o stack (o compose fica em docker/, por isso o --env-file explicito)
docker compose --env-file .env -f docker/docker-compose.yml up -d
docker compose --env-file .env -f docker/docker-compose.yml ps
```

Acesse `https://localhost:443` com `DASHBOARD_USERNAME` / `DASHBOARD_PASSWORD` definidos no `.env`. O aviso de certificado autoassinado é esperado nesse tipo de instalação. Para qualquer uso real, troque também os hashes em `docker/config/wazuh_indexer/internal_users.yml`.

No agente Ubuntu, configure `<localfile>` para `/var/log/auth.log` com `<log_format>syslog</log_format>` em `/var/ossec/etc/ossec.conf`, reinicie o `wazuh-agent` e confirme o status `Active` em **Agents → Manage Agents**.

Para gerar os eventos de teste (apenas contra `127.0.0.1`):

```bash
bash gerar-eventos.sh
```

Para investigar: **Threat Hunting → Events**, período `Today`, filtro `rule.id:5710`.

Para encerrar e liberar os volumes do indexer:

```bash
docker compose --env-file .env -f docker/docker-compose.yml down -v
```

## 📸 Evidências

| ID | Arquivo | O que comprova |
| :---: | :--- | :--- |
| E01 | [01-versoes-docker.png](./evidencias/01-versoes-docker.png) | Docker 29.8.0 e Docker Compose v5.5.1 |
| E02 | [02-certificados-gerados.png](./evidencias/02-certificados-gerados.png) | Certificados gerados antes de subir os serviços |
| E03 | [03-containers-ativos.png](./evidencias/03-containers-ativos.png) | manager, indexer e dashboard ativos |
| E04 | [04-dashboard-acessivel.png](./evidencias/04-dashboard-acessivel.png) | Dashboard autenticado |
| E05 | [05-agente-active.png](./evidencias/05-agente-active.png) | Agente `linux-lab`, ID 001, `Active` |
| E06 | [06-servico-ssh.png](./evidencias/06-servico-ssh.png) | OpenSSH ativo e escutando na porta 22 |
| E07 | [07-logs-auth-local.png](./evidencias/07-logs-auth-local.png) | `Invalid user`, `Failed password` e `Accepted password` |
| E08 | [08-config-coleta-agente.png](./evidencias/08-config-coleta-agente.png) | Bloco `<localfile>` para `/var/log/auth.log` |
| E09 | [09-eventos-dashboard.png](./evidencias/09-eventos-dashboard.png) | 8 alertas da regra 5710 no Threat Hunting |
| E10 | [10-detalhe-alerta.png](./evidencias/10-detalhe-alerta.png) | Alerta expandido: `rule.id: 5710`, `rule.level: 5`, `timestamp` |

## ✅ Resultados Obtidos

| Tipo de evento | Usuário | Regra | Severidade | Descrição |
| :--- | :--- | :---: | :---: | :--- |
| Usuário inexistente | usuario_inexistente | 5710 | 5 | Attempt to login using a non-existent user |
| Senha incorreta | labuser | não destacada na captura | não informada | sshd: authentication failed |
| Força bruta | labuser | não destacada na captura | não informada | sshd: brute force trying to get access to the system |
| Login legítimo | labuser | não destacada na captura | não informada | Accepted password for labuser |

## 💡 O que esta prática exercitou

- Fluxo completo de um SIEM: **coleta → envio → correlação por regras → alerta → investigação**.
- Diferença prática entre `Accepted password` (sucesso) e `Invalid user` / `Failed password` (falha).
- Leitura de campos do alerta: `rule.id`, `rule.level`, `timestamp`, agente, usuário e IP de origem.
- Resolução de problemas reais do ambiente: conflito de porta 9200, certificado autoassinado e crescimento do VHDX do Docker.

## 🔒 Segurança e versionamento

Certificados, chaves privadas e credenciais **não são versionados** (ver `.gitignore`). O compose lê as senhas do `.env`, o dashboard lê a API do `wazuh.yml` local e o repositório mantém somente `.env.example` e `wazuh.yml.example` com placeholders. Os hashes em `internal_users.yml` continuam sendo os padrão de demonstração.

## 📚 Referências

- [wazuh/wazuh-docker](https://github.com/wazuh/wazuh-docker): tag v4.14.10 (arquivos de implantação adaptados em `docker/`)
- [Documentação oficial do Wazuh](https://documentation.wazuh.com/)
