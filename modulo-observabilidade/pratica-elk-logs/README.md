# Gerenciamento Centralizado de Logs com Elastic Stack (ELK)

> Implementar um ambiente de gerenciamento e análise centralizada de logs com **Elasticsearch**, **Logstash** e **Kibana** em containers, ingerindo um log de aplicação web e construindo visualizações por nível de severidade.

---

## 🎯 Objetivos de Aprendizagem

- Entender o papel de cada componente da stack: **coleta**, **processamento**, **armazenamento** e **visualização**.
- Subir a stack completa com **Docker Compose**, sem instalar nada no host.
- Configurar um pipeline de ingestão no **Logstash** com **grok** e normalização de data.
- Indexar os eventos no **Elasticsearch** e validar a ingestão.
- Criar **Data View**, consultas e filtros no **Kibana**.
- Construir **visualizações** e um **dashboard** por nível de severidade (`INFO`, `WARNING`, `ERROR`).

---

## 🏗️ Arquitetura da Prática

```text
Aplicação (log simulado)
        │
        ▼
  logs/app.log
        │
        ▼
┌──────────────────┐        ┌───────────────────┐        ┌──────────────────┐
│     Logstash     │  HTTP  │   Elasticsearch   │  HTTP  │      Kibana      │
│  input: file     │───────▶│  indexação e      │◀───────│  consultas,      │
│  filter: grok    │        │  busca            │        │  visualizações   │
│  output: elastic │        │  aponti-logs-*    │        │  e dashboard     │
└──────────────────┘        └───────────────────┘        └──────────────────┘
```

- **Logstash:** lê o arquivo de log, extrai os campos com `grok`, ajusta o `@timestamp` e envia ao Elasticsearch.
- **Elasticsearch:** armazena e indexa os eventos no índice `aponti-logs-AAAA.MM.DD`.
- **Kibana:** consulta os índices, permite filtrar por campo e montar as visualizações.

---

## 📁 Estrutura de Arquivos

```text
pratica-elk-logs/
├── README.md
├── .env.example
├── docker-compose.yml
├── logstash/
│   └── logstash.conf
├── logs/
│   └── app.log
└── evidencias/
```

- `docker-compose.yml`: define os três serviços, volumes e a rede interna.
- `logstash/logstash.conf`: pipeline de entrada, filtros e saída.
- `logs/app.log`: log simulado de aplicação web com níveis `INFO`, `WARNING` e `ERROR`.
- `.env.example`: modelo das variáveis de ambiente (versão da stack e portas).

---

## 🧰 Pré-requisitos

- **Docker Desktop** em execução (Windows com WSL2).
- Pelo menos **4 GB de RAM** disponíveis para o Docker (Elasticsearch é o componente mais pesado).
- Portas `9200` (Elasticsearch) e `5601` (Kibana) livres no host.

Confirme o ambiente:

```powershell
docker version
docker compose version
```

---

## 🚀 Passo a Passo da Prática

Todos os comandos devem ser executados na pasta da prática:

```powershell
cd modulo-observabilidade/pratica-elk-logs
```

### Passo 1: Preparar as variáveis de ambiente

```powershell
Copy-Item .env.example .env
```

O `.env` guarda apenas configuração local (versão da stack e portas) e não deve ser versionado.

### Passo 2: Subir a stack

```powershell
docker compose up -d
docker compose ps
```

A primeira execução baixa as imagens da Elastic Stack e pode levar alguns minutos. O Logstash e o Kibana só sobem depois que o Elasticsearch estiver saudável (`condition: service_healthy`).

Acompanhe a inicialização:

```powershell
docker compose logs -f elasticsearch
docker compose logs -f logstash
```

### Passo 3: Validar o Elasticsearch

```powershell
curl.exe -s http://localhost:9200/_cluster/health?pretty
```

O campo `status` deve retornar `green` ou `yellow` (single-node com réplica não alocada é `yellow`, e isso é esperado).

### Passo 4: Confirmar a ingestão dos logs

```powershell
curl.exe -s "http://localhost:9200/_cat/indices/aponti-logs-*?v"
curl.exe -s "http://localhost:9200/aponti-logs-*/_count?pretty"
```

O índice `aponti-logs-*` deve existir com a quantidade de documentos equivalente às linhas do `app.log`.

Para ver um documento já parseado:

```powershell
curl.exe -s "http://localhost:9200/aponti-logs-*/_search?size=1&pretty"
```

Confira se os campos `level`, `service`, `http_method`, `request_path`, `status_code`, `response_time_ms` e `client_ip` foram extraídos. Se a linha não foi parseada, o evento recebe a tag `_grokparsefailure`.

### Passo 5: Acessar o Kibana

Abra `http://localhost:5601` no navegador. Na primeira execução, o Kibana pode levar de 1 a 2 minutos para responder.

### Passo 6: Criar o Data View

1. Acesse **Stack Management → Data Views**.
2. Clique em **Create data view**.
3. Em **Index pattern**, informe `aponti-logs-*`.
4. Em **Timestamp field**, selecione `@timestamp`.
5. Salve com o nome `Aponti Logs`.

Sem o Data View, a aba **Discover** fica vazia: é o passo que costuma ser esquecido.

### Passo 7: Explorar no Discover

1. Abra **Discover** e selecione o Data View `Aponti Logs`.
2. Ajuste o período para **Last 24 hours** (ou o intervalo em que os logs foram gerados).
3. Adicione as colunas `level`, `service`, `status_code` e `response_time_ms`.
4. Aplique filtros, por exemplo:

```text
level: "ERROR"
```

```text
level: "ERROR" or level: "WARNING"
```

```text
status_code >= 500
```

5. Salve a busca para reutilizar no dashboard.

### Passo 8: Construir as visualizações

Em **Visualize Library → Create visualization**:

| Visualização | Tipo sugerida | Configuração |
| :--- | :--- | :--- |
| Registros por severidade | Pie ou Bar | Eixo/agregação por `level.keyword`, métrica `Count` |
| Erros por serviço | Bar | Filtro `level: "ERROR"`, agregação por `service.keyword` |
| Latência média por rota | Line | Métrica `Average` de `response_time_ms`, agregação por `request_path.keyword` |
| Requisições com status 5xx | Data table | Filtro `status_code >= 500`, colunas `service`, `request_path`, `status_code` |

Cada visualização deve ser salva na biblioteca com um nome descritivo.

### Passo 9: Montar o dashboard

1. Acesse **Dashboard → Create dashboard**.
2. Adicione as visualizações criadas no passo anterior.
3. Salve como `Aponti - Logs da Aplicação`.
4. Ajuste o intervalo de tempo e confirme que os filtros afetam todos os painéis.

### Passo 10: Encerrar e limpar

```powershell
docker compose down
```

Para remover também os dados indexados:

```powershell
docker compose down -v
```

> O volume `aponti_es_data` guarda os índices. Sem `-v`, os dados permanecem entre execuções.

---

## 🔁 Reingestão dos logs

O pipeline usa `sincedb_path => "/dev/null"`, então o Logstash relê o `app.log` do início a cada reinício:

```powershell
docker compose restart logstash
```

Como o índice é diário (`aponti-logs-AAAA.MM.DD`), reiniciar o Logstash **duplica** os documentos no índice do dia. Para recomeçar do zero:

```powershell
docker compose down -v
docker compose up -d
```

Ou apague apenas o índice:

```powershell
curl.exe -X DELETE "http://localhost:9200/aponti-logs-*"
docker compose restart logstash
```

---

## 🧪 Comandos Úteis

| Objetivo | Comando |
| :--- | :--- |
| Subir a stack | `docker compose up -d` |
| Ver status dos serviços | `docker compose ps` |
| Acompanhar logs | `docker compose logs -f logstash` |
| Saúde do cluster | `curl.exe -s http://localhost:9200/_cluster/health?pretty` |
| Listar índices | `curl.exe -s "http://localhost:9200/_cat/indices/aponti-logs-*?v"` |
| Contar documentos | `curl.exe -s "http://localhost:9200/aponti-logs-*/_count?pretty"` |
| Apagar índices | `curl.exe -X DELETE "http://localhost:9200/aponti-logs-*"` |
| Reiniciar só o Logstash | `docker compose restart logstash` |
| Derrubar tudo | `docker compose down` |
| Derrubar e apagar dados | `docker compose down -v` |

---

## 🛠️ Solução de Problemas

| Sintoma | Causa provável | Solução |
| :--- | :--- | :--- |
| Elasticsearch reinicia em loop | Memória insuficiente no Docker | Aumente a RAM do Docker Desktop (mínimo 4 GB) ou reduza `ES_JAVA_OPTS` |
| `docker compose ps` mostra `unhealthy` | Cluster ainda inicializando | Aguarde o `start_period` do healthcheck e acompanhe com `docker compose logs -f elasticsearch` |
| Kibana retorna "Kibana server is not ready yet" | Kibana ainda subindo | Aguarde 1 a 2 minutos e recarregue |
| `Discover` sem resultados | Data View não criado ou período errado | Crie o Data View `aponti-logs-*` e amplie o intervalo de tempo |
| Eventos com `_grokparsefailure` | Linha do log fora do formato esperado | Compare a linha com o padrão do `logstash.conf` e ajuste o `grok` |
| Índice não aparece | Logstash não conseguiu ler o arquivo | Verifique `docker compose logs logstash` e o caminho `/usr/share/logstash/logs/app.log` |
| Porta 9200 ou 5601 em uso | Outro serviço ocupando a porta | Altere `ES_PORT`/`KIBANA_PORT` no `.env` |

---

## ✅ Resultados Obtidos

| Verificação | Resultado |
| :--- | :--- |
| Serviços | Elasticsearch `healthy`, Logstash e Kibana `Up` |
| Cluster | `yellow` (esperado em single-node, 1 réplica não alocada) |
| Índice | `aponti-logs-2026.11.08` (35 documentos) |
| Severidades | INFO 23 · WARNING 6 · ERROR 6 |
| Parsing | 0 eventos com `_grokparsefailure` |
| Consulta KQL | `level.keyword : "ERROR"` → 6 hits |
| Kibana | Data View, visualização e dashboard salvos |


> A atividade não exige relatório técnico detalhado: o foco é comprovar o funcionamento das consultas, a interpretação dos níveis de severidade e a organização das visualizações.

---

## 📸 Evidências

<details>
<summary>Clique para visualizar as capturas de tela</summary>

### Serviços em execução
![Containers ativos](./evidencias/01-containers-ativos.png)

### Índice criado e documentos ingeridos
![Índice criado](./evidencias/02-indice-criado.png)

### Consulta no Discover: `level.keyword : "ERROR"`
![Discover com filtro de erro](./evidencias/03-discover-filtro-error.png)

### Visualização por nível de severidade
![Visualização por severidade](./evidencias/04-visualizacao-severidade.png)

### Dashboard salvo
![Dashboard](./evidencias/05-dashboard.png)

</details>

---

## 💡 Conclusão

O ambiente demonstra o fluxo completo de observabilidade: o Logstash coleta e normaliza, o Elasticsearch indexa e o Kibana transforma os eventos em resposta visual. Com os campos extraídos, perguntas operacionais deixam de exigir acesso ao container e passam a ser consultas: quantos erros por serviço, qual rota tem maior latência, qual faixa de horário concentra falhas. É a base para alarme, correlação e investigação de incidentes em ambientes distribuídos.

Nesta execução, os **35 eventos processados (INFO 23, WARNING 6, ERROR 6)**, a consulta KQL com 6 erros e o dashboard salvo confirmam o fluxo de ponta a ponta descrito acima: da leitura do `app.log` à visualização no Kibana.
