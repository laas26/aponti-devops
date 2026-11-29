# Centralização e Análise de Logs com Filebeat, Elasticsearch e Kibana

> Fluxo de logs do Nginx centralizado no Elasticsearch e consultado no Kibana, montado em Windows 11 com Docker Desktop.

---

## 🎯 Objetivos de Aprendizagem

- Entender o fluxo de centralização de logs: geração → coleta → transporte → indexação → consulta.
- Reconhecer a função do Filebeat como agente collector dos arquivos de log do Nginx.
- Armazenar e indexar os eventos no Elasticsearch.
- Utilizar o Discover do Kibana para localizar e interpretar os registros.
- Diferenciar requisições HTTP `200` e `404` nos logs de acesso.
- Relacionar a centralização de logs com a investigação de problemas em ambientes de TI.

---

## 🏗️ Arquitetura da Prática

```text
Navegador / cliente HTTP
        │
        ▼
   Nginx (container, porta 8080)
        │ grava access.log e error.log
        ▼
   Volume compartilhado nginx-logs
        │
        ▼
   Filebeat (container)
        │ envia eventos
        ▼
 Elasticsearch (container, porta 9200)
        │ indexa documentos
        ▼
   Kibana (container, porta 5601)
        │
        ▼
   Discover / busca e análise
```

A prática centraliza os logs de uma aplicação Linux em container. O log nativo do Windows e os serviços do host não entram neste fluxo; essa coleta ficaria como extensão específica de cada sistema operacional.

---

## 📁 Estrutura de Arquivos

```text
aula-37-logs/
├── compose.yaml
├── filebeat/
│   └── filebeat.yml
└── evidencias/
    ├── 01-containers-ativos.png
    ├── 02-filebeat-coleta.png
    ├── 03-indices-elasticsearch.png
    └── 04-kibana-discover.png
```

> O guia sugere a pasta `~/aula-37-logs`. Os arquivos desta atividade foram organizados dentro do módulo de observabilidade, no repositório.

---

## 🧰 Pré-requisitos

- Windows 10 ou 11 com **Docker Desktop** em funcionamento, preferencialmente com backend WSL2.
- **Docker Compose Plugin** disponível.
- **curl** e **PowerShell** para as requisições e consultas.
- Acesso à internet para o download das imagens na primeira execução.

---

## 🚀 Passo a Passo da Prática

### Passo 1: Preparação do ambiente

A pasta da atividade foi criada com `compose.yaml` na raiz e `filebeat/filebeat.yml` na subpasta. A estrutura seguiu o modelo do guia, com os registros organizados em `evidencias/`.

### Passo 2: Configuração dos serviços

O `compose.yaml` definiu quatro serviços na rede `aula37`:

- **Nginx:** imagem `nginx:1.27`, exposto na porta `8080` e responsável por gravar `access.log` e `error.log`.
- **Elasticsearch:** imagem `8.17.6`, porta `9200`, `discovery.type=single-node`, heap de 512 MB e limite de 1 GB de memória.
- **Kibana:** imagem `8.17.6`, porta `5601`, apontando para `http://elasticsearch:9200`.
- **Filebeat:** imagem `8.17.6`, com o arquivo de configuração montado somente para leitura.

Os volumes nomeados `nginx-logs`, `es-data` e `filebeat-data` mantiveram a persistência dos arquivos. O volume `nginx-logs` foi montado no Nginx e no Filebeat, permitindo que ambos enxergassem os mesmos arquivos.

Dois ajustes foram necessários em relação ao modelo do guia:

- A imagem oficial do Nginx mantém `access.log` e `error.log` como symlinks para `/dev/stdout` e `/dev/stderr`. O comando do container substitui esses links por arquivos regulares antes de iniciar o serviço; sem isso, o volume compartilhado não receberia as requisições.
- O Filebeat foi iniciado com `-e` para que as mensagens de conexão e publicação aparecessem no `docker compose logs`.

O `filebeat.yml` configurou o input `filestream` para `/var/log/nginx/*.log` e o output Elasticsearch em `http://elasticsearch:9200`, com `setup.ilm.enabled: false`.

### Passo 3: Inicialização do ambiente

```bash
docker compose config
docker compose pull
docker compose up -d
docker compose ps
```

Os quatro containers apareceram em execução, conforme a evidência 01. O Elasticsearch respondeu com a versão `8.17.6` e o cluster em estado `green`. O Kibana respondeu `HTTP 200` em `/api/status` com todos os serviços disponíveis.

### Passo 4: Geração e coleta de logs

```bash
curl http://localhost:8080
curl http://localhost:8080/pagina-inexistente
curl http://localhost:8080/
```

As respostas foram `200`, `404` e `200`. O `access.log` registrou as três requisições, incluindo o caminho `/pagina-inexistente` e os códigos de resposta.

Os logs do Filebeat mostraram `elasticsearch url: http://elasticsearch:9200`, `Connection to backoff(elasticsearch(http://elasticsearch:9200)) established` e as métricas de publicação com eventos `published` e `acked`, registradas na evidência 02.

A consulta ao Elasticsearch confirmou o índice `.ds-filebeat-8.17.6-2026.11.29-000001`, com os documentos chegando ao cluster (evidência 03).

### Passo 5: Consulta e análise no Kibana

O Data View `filebeat-*` foi criado com `@timestamp` como campo de tempo e definido como padrão. No Discover, o intervalo foi ajustado para a última hora e os eventos do Nginx apareceram na lista, incluindo as requisições com `200` e `404` (evidência 04).

Os campos observados nos documentos foram `@timestamp`, `log.file.path`, `log.offset`, `message`, `host.name`, `agent.type` e `agent.version`. A mensagem manteve a linha original do `access.log`, com IP de origem, método, caminho, protocolo e código HTTP.

---

## 📸 Evidências

| ID | Arquivo | O que comprova |
| :---: | :--- | :--- |
| E01 | [01-containers-ativos.png](./evidencias/01-containers-ativos.png) | Nginx, Elasticsearch, Kibana e Filebeat em execução |
| E02 | [02-filebeat-coleta.png](./evidencias/02-filebeat-coleta.png) | Conexão do Filebeat com o Elasticsearch e eventos publicados |
| E03 | [03-indices-elasticsearch.png](./evidencias/03-indices-elasticsearch.png) | Índice `filebeat-*` criado e contagem de documentos |
| E04 | [04-kibana-discover.png](./evidencias/04-kibana-discover.png) | Eventos do Nginx consultados no Discover |

<details>
<summary>Clique para visualizar os registros</summary>

### Containers em execução

![Containers](./evidencias/01-containers-ativos.png)

### Coleta pelo Filebeat

![Filebeat](./evidencias/02-filebeat-coleta.png)

### Índice no Elasticsearch

![Elasticsearch](./evidencias/03-indices-elasticsearch.png)

### Consulta no Kibana

![Discover](./evidencias/04-kibana-discover.png)

</details>

---

## ✅ Resultados Obtidos

| Verificação | Resultado |
| :--- | :--- |
| Containers | nginx, elasticsearch, kibana e filebeat em execução |
| Elasticsearch | versão 8.17.6, cluster `green` |
| Kibana | `/api/status` com `HTTP 200` e serviços disponíveis |
| Requisições geradas | `200`, `404` e `200` |
| Log do Nginx | linhas com método, caminho, protocolo e código HTTP |
| Filebeat | conexão estabelecida com `elasticsearch:9200` e eventos publicados |
| Índice | `.ds-filebeat-8.17.6-2026.11.29-000001` com os eventos coletados |
| Data View | `filebeat-*`, campo de tempo `@timestamp` |
| Discover | eventos do Nginx localizados, incluindo `200` e `404` |

---

## 📝 Questões de Fixação

**a) Qual é a função do Filebeat na arquitetura implementada?**

O Filebeat atua como agente coletor. Ele acompanha os arquivos `access.log` e `error.log` do Nginx no volume compartilhado, lê as novas linhas e encaminha cada uma como um evento ao Elasticsearch.

**b) Qual é a responsabilidade do Elasticsearch nesse fluxo?**

O Elasticsearch recebe os eventos enviados pelo Filebeat, processa os documentos, cria o índice e os armazena de forma indexada para permitir buscas rápidas.

**c) Qual é a importância do Kibana para a análise dos logs?**

O Kibana oferece a interface de consulta. Por meio do Discover, os eventos indexados podem ser filtrados, ordenados e inspecionados por campo, transformando documentos brutos em informação legível para investigação.

**d) Por que centralizar logs pode facilitar a identificação e a resolução de problemas em ambientes de TI?**

Porque reúne em um único lugar registros que antes estavam dispersos entre aplicações e máquinas. Com os eventos centralizados e indexados, é possível correlacionar falhas, comparar períodos e localizar a origem de um problema sem consultar cada serviço isoladamente.

**e) O que diferencia um registro HTTP 200 de um registro HTTP 404? Como essas informações podem ajudar na investigação de problemas?**

`200` indica que a requisição foi atendida com sucesso; `404` indica que o recurso solicitado não existe no servidor. Nos logs, o código diferencia acessos normais de tentativas de caminhos inválidos. Isso ajuda a detectar links quebrados, erros de configuração, varreduras automáticas ou falhas de navegação.

---

## 💡 Conclusão

A atividade demonstrou o fluxo completo de centralização de logs com containers: o Nginx gerou os registros de acesso e erro, o volume compartilhado os disponibilizou ao Filebeat, o Elasticsearch os indexou e o Kibana permitiu consultá-los no Discover. A geração de respostas `200` e `404` mostrou como códigos HTTP diferentes aparecem nos eventos e como essa informação contribui para a investigação. O ajuste nos symlinks do Nginx foi necessário para que os arquivos do volume fossem reais e legíveis pelo agente, e o `-e` no Filebeat tornou visível a comunicação com o Elasticsearch.
