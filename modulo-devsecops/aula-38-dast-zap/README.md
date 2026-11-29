# Análise Dinâmica de Segurança com OWASP ZAP

> Aplicação intencionalmente vulnerável (OWASP Juice Shop) submetida a uma varredura DAST com OWASP ZAP, com geração e interpretação dos alertas encontrados.

---

## 🎯 Objetivos de Aprendizagem

- Reconhecer o OWASP Juice Shop como aplicação-alvo em um laboratório isolado.
- Compreender a atuação do OWASP ZAP como ferramenta DAST.
- Distinguir análise passiva (Baseline Scan) de análise ativa (Full Scan).
- Interpretar alertas quanto ao nome, risco, confiança, URL, evidência e solução.
- Relacionar os achados com impactos possíveis em uma aplicação real.
- Correlacionar a prática com segurança integrada ao ciclo de desenvolvimento.

---

## 🖥️ Identificação do Ambiente

| Item | Registro |
| :--- | :--- |
| Sistema operacional | Windows 11 com Docker Desktop e backend WSL2 |
| Docker Engine / Compose | Docker Engine 29.8.0 com Docker Compose Plugin |
| Aplicação-alvo | OWASP Juice Shop 20.5.0 (`bkimminich/juice-shop:latest`) |
| Ferramenta de análise | OWASP ZAP 2.17.0 (`ghcr.io/zaproxy/zaproxy:stable`) |
| Rede Docker | `aula38`, bridge, compartilhada pelos dois serviços |
| Porta exposta | `3000` para o Juice Shop no host |
| Diretório de relatórios | `reports/`, montado em `/zap/wrk` no contêiner do ZAP |

O ZAP foi definido com o perfil `scan` no Compose. O serviço permaneceu disponível para execução sob demanda, sem iniciar junto com a aplicação. O volume `./reports` garantiu que os relatórios ficassem persistidos no repositório após o encerramento dos contêineres.

---

## 📁 Estrutura de Arquivos

```text
aula-38-dast-zap/
├── compose.yaml
├── reports/
│   ├── report_html.html
│   ├── report_json.json
│   ├── report_full_html.html
│   ├── report_full_json.json
│   ├── zap.yaml
│   └── zap.out
└── evidencias/
    ├── 01-juice-shop-executando.png
    ├── 02-zap-baseline-scan.png
    ├── 03-relatorio-zap-resumo.png
    ├── 04-relatorio-zap-alerta-csp.png
    └── 05-full-scan-resumo.png
```

O `compose.yaml` declarou dois serviços na mesma rede:

- **juice-shop:** imagem `bkimminich/juice-shop:latest`, nome `aula38-juice-shop`, porta `3000:3000`.
- **zap:** imagem `ghcr.io/zaproxy/zaproxy:stable`, perfil `scan`, diretório de trabalho `/zap/wrk`, montagem `./reports:/zap/wrk`.

---

## 🧰 Pré-requisitos

- Windows 10 ou 11 com **Docker Desktop** em funcionamento, preferencialmente com backend WSL2.
- **Docker Compose Plugin** disponível.
- Acesso à internet para o download das imagens na primeira execução.

---

## 🚀 Passo a Passo da Prática

### Passo 1: Preparação do ambiente

A pasta da atividade foi criada dentro do módulo de DevSecOps, com `compose.yaml` na raiz e as pastas `reports/` e `evidencias/`. A sintaxe do Compose foi validada antes da subida dos serviços.

### Passo 2: Inicialização da aplicação-alvo

```bash
docker compose up -d juice-shop
```

A imagem foi baixada e o contêiner iniciou em poucos segundos. A página inicial em `http://localhost:3000` foi carregada com sucesso, apresentando o texto de apresentação do OWASP Juice Shop, o menu de produtos e a identidade visual da aplicação (evidência 01). Os logs do contêiner confirmaram `Server listening on port 3000`.

### Passo 3: Execução do OWASP ZAP Baseline

```bash
docker compose run --rm zap zap-baseline.py \
  -t http://juice-shop:3000 \
  -r report_html -J report_json -m 5 -I
```

O alvo foi informado pelo nome do serviço na rede Docker, sem depender da porta publicada no host. O parâmetro `-m 5` limitou o spider a cinco minutos, `-r` gerou o relatório HTML, `-J` gerou o relatório JSON e `-I` evitou falha na saída devido aos avisos.

A varredura percorreu 116 URLs e aplicou apenas regras passivas, sem enviar ataques ativos. O terminal registrou 62 verificações aprovadas, 6 avisos novos e nenhuma falha (evidência 02). Os relatórios `report_html.html` e `report_json.json` foram gravados em `reports/`.

### Passo 4: Análise dos resultados

O relatório HTML apresentou o resumo por nível de risco e a lista de alertas (evidência 03). O detalhe de cada alerta trouxe descrição, URL, método, parâmetro, evidência, outras informações, solução e referências (evidência 04). O relatório JSON complementou a leitura com o campo de confiança, expresso em `riskdesc` como `Risco (Confiança)`.

Foram identificados 8 alertas no Baseline: 2 de risco médio, 3 de risco baixo e 3 informativos. Nenhum foi classificado como falha pelo perfil padrão do Baseline.

### Passo 5: Demonstração de análise ativa (Full Scan)

```bash
docker compose run --rm zap zap-full-scan.py \
  -t http://juice-shop:3000 \
  -m 2 -T 8 -r report_full_html -J report_full_json -I
```

A execução ativa foi limitada ao Juice Shop local e ao tempo definido para spider e passive scan. Foram enviadas requisições com payloads contra parâmetros e caminhos da aplicação. O resultado trouxe 7 avisos novos e 135 verificações aprovadas (evidência 05).

A comparação entre as duas execuções está registrada abaixo:

| Aspecto | Baseline Scan | Full Scan |
| :--- | :--- | :--- |
| Tipo de análise | Passiva | Ativa, com envio de payloads |
| URLs percorridas | 116 | Superiores, com fuzzing de parâmetros |
| Alertas distintos | 8 | 12 |
| Avisos novos | 6 | 7 |
| Verificações aprovadas | 62 | 135 |
| Achados exclusivos | Nenhum | `Backup File Disclosure`, `Bypassing 403`, `CORS Misconfiguration`, `User Agent Fuzzer` |
| Alteração de estado | Não observada | Requisições ativas contra a aplicação local |

O Full Scan revelou arquivos de backup expostos em `/ftp` e uma diferença de tratamento entre respostas `403` e `200` ao usar codificação `%2e` no caminho. Esses dois problemas não apareceram na análise passiva.

### Passo 6: Encerramento do laboratório

```bash
docker compose down
```

Os contêineres e a rede `aula38` foram removidos. Os relatórios em `reports/` permaneceram disponíveis fora do ciclo de vida dos contêineres.

---

## 📸 Evidências


<details>
<summary>Clique para visualizar os registros</summary>

### Aplicação em execução

![Juice Shop](./evidencias/01-juice-shop-executando.png)

### Execução do Baseline Scan

![Baseline](./evidencias/02-zap-baseline-scan.png)

### Resumo do relatório HTML

![Resumo](./evidencias/03-relatorio-zap-resumo.png)

### Detalhe do alerta de CSP

![CSP](./evidencias/04-relatorio-zap-alerta-csp.png)

### Resumo do Full Scan

![Full Scan](./evidencias/05-full-scan-resumo.png)

</details>

---

## ✅ Resultados Obtidos

| Verificação | Resultado |
| :--- | :--- |
| Aplicação-alvo | Juice Shop 20.5.0 com HTTP 200 em `localhost:3000` |
| ZAP | versão 2.17.0, executado em contêiner pela rede `aula38` |
| Baseline Scan | 116 URLs, 62 PASS, 6 WARN-NEW, 0 FAIL-NEW |
| Relatório Baseline | `report_html.html` e `report_json.json` gerados em `reports/` |
| Alertas no Baseline | 8 (2 médios, 3 baixos, 3 informativos) |
| Full Scan | 135 PASS, 7 WARN-NEW, 0 FAIL-NEW |
| Relatório Full Scan | `report_full_html.html` e `report_full_json.json` gerados em `reports/` |
| Alertas no Full Scan | 12, com 4 achados exclusivos da análise ativa |
| Encerramento | `docker compose down` executado com relatórios preservados |

---

## 🔍 Análise dos Alertas

### 1. Content Security Policy (CSP) Header Not Set

| Campo | Registro |
| :--- | :--- |
| Alerta | Content Security Policy (CSP) Header Not Set |
| Risco / Confiança | **Medium / High** |
| URL | `http://juice-shop:3000` |
| Evidência | Campo de evidência vazio; a detecção decorre da ausência do cabeçalho na resposta |
| Problema | A aplicação não envia a diretiva `Content-Security-Policy`, que restringe as origens permitidas para scripts, estilos, frames e outros recursos. |
| Impacto | Sem essa camada, uma falha de XSS ou de injeção pode carregar código de domínios externos, facilitar roubo de dados, desfiguração da página e distribuição de malware. |
| Solução do ZAP | Configurar o cabeçalho `Content-Security-Policy` no servidor web, no servidor de aplicação ou no balanceador. |

### 2. Cross-Domain Misconfiguration

| Campo | Registro |
| :--- | :--- |
| Alerta | Cross-Domain Misconfiguration |
| Risco / Confiança | **Medium / Medium** |
| URL | `http://juice-shop:3000/assets/public/favicon_js.ico` |
| Evidência | `Access-Control-Allow-Origin: *` |
| Problema | A política CORS permite leitura de respostas por qualquer domínio, conforme o cabeçalho `Access-Control-Allow-Origin: *`. |
| Impacto | Uma página maliciosa aberta no navegador da vítima consegue consultar recursos sem autenticação da aplicação. Em cenários com dados sensíveis ou autenticação fraca, isso pode expor informações a terceiros. |
| Solução do ZAP | Restringir `Access-Control-Allow-Origin` a domínios confiáveis ou remover os cabeçalhos CORS, mantendo a Same Origin Policy. |

### 3. Dangerous JS Functions

| Campo | Registro |
| :--- | :--- |
| Alerta | Dangerous JS Functions |
| Risco / Confiança | **Low / Low** |
| URL | `http://juice-shop:3000/chunk-ChpS9ZCw.js` |
| Evidência | `bypassSecurityTrustHtml(` |
| Problema | O código entregue ao navegador usa uma função que contorna a sanitização automática de HTML. |
| Impacto | Se conteúdo controlado pelo usuário chegar a essa função, o navegador pode interpretar marcações maliciosas e executar scripts. A confiança baixa indica necessidade de revisão manual antes de concluir o risco real. |
| Solução do ZAP | Consultar as referências da regra e revisar o uso da função, evitando sua aplicação sobre dados não confiáveis. |

### 4. Backup File Disclosure (Full Scan)

| Campo | Registro |
| :--- | :--- |
| Alerta | Backup File Disclosure |
| Risco / Confiança | **Medium / Medium** |
| URL | `http://juice-shop:3000/ftp/quarantine%20-%20Copy` |
| Evidência | Cópia de `http://juice-shop:3000/ftp/quarantine` disponível em outro caminho |
| Problema | O servidor expôs 31 cópias de arquivos com nomes alternativos de backup. |
| Impacto | Arquivos de backup frequentemente contêm configurações, credenciais ou código-fonte que não deveriam estar acessíveis publicamente. |
| Solução do ZAP | Evitar edição de arquivos diretamente no servidor e remover arquivos desnecessários, incluindo arquivos ocultos e cópias. |

### 5. Bypassing 403 (Full Scan)

| Campo | Registro |
| :--- | :--- |
| Alerta | Bypassing 403 |
| Risco / Confiança | **Medium / Medium** |
| URL | `http://juice-shop:3000/%2e/ftp/coupons_2013.md.bak` |
| Evidência | Resposta `200 OK` para caminho que normalmente retorna `403 Forbidden` |
| Problema | Um payload de codificação `%2e` alterou a interpretação do caminho e permitiu acesso a um recurso protegido. |
| Impacto | Controles de acesso baseados apenas na correspondência literal da URL podem ser contornados, expondo arquivos restritos. |
| Solução do ZAP | Normalizar e validar caminhos no servidor antes de aplicar regras de autorização, garantindo que a decisão use o resource efetivo. |

---

## 🔎 Comparação entre as Varreduras

| Critério | Análise passiva (Baseline) | Análise ativa (Full Scan) |
| :--- | :--- | :--- |
| Comportamento | Observa requisições e respostas sem injetar ataques | Envia payloads e fuzza parâmetros e cabeçalhos |
| Risco para a aplicação | Baixo | Pode alterar estado e dados |
| Velocidade | Rápida | Mais lenta e intensiva em CPU/memória |
| Tipos de achado | Cabeçalhos, configuração, informações expostas | Injeção, traversal, bypass de controle de acesso, backup exposto |
| Uso típico | Gate rápido em CI ou verificação inicial | Auditoria mais profunda em ambiente controlado |

---

## 📝 Questões de Fixação

**a) Qual é a finalidade do OWASP ZAP dentro de um processo de segurança de aplicações?**

O OWASP ZAP é uma ferramenta de teste dinâmico de segurança. Ele inspeciona a aplicação em execução, observa requisições e respostas, identifica configurações inseguras e pode enviar payloads para verificar vulnerabilidades. Na prática, oferece uma visão do que um atacante enxergaria a partir do exterior, sem exigir acesso ao código-fonte.

**b) O que significa DAST e como essa abordagem funciona?**

DAST significa *Dynamic Application Security Testing*. A abordagem analisa a aplicação enquanto ela está rodando, tratando-a como uma caixa-preta: a ferramenta interage com interfaces e endpoints, examina respostas HTTP, cabeçalhos, mensagens de erro e comportamentos, buscando evidências de falhas exploráveis. Não depende da leitura do código, mas exige um ambiente onde a aplicação esteja disponível.

**c) Qual é a diferença entre uma análise passiva (Baseline Scan) e uma análise ativa (Full Scan)?**

A análise passiva apenas observa o tráfego e as respostas, sem modificar o comportamento da aplicação; por isso é rápida e segura para execução frequente. A análise ativa envia requisições especialmente construídas para provocar respostas diferentes, testando injeções, travessia de diretórios e burla de controles. Ela encontra mais problemas, consome mais recursos e pode alterar dados da aplicação, por isso foi restrita ao Juice Shop local.

**d) Por que é importante realizar testes de segurança antes de disponibilizar uma aplicação em produção?**

Porque falhas descobertas depois da publicação já estão expostas a usuários e atacantes. Testes prévios reduzem a janela de exploração, diminuem o custo de correção e evitam incidentes com dados, reputação e indisponibilidade. No laboratório, os achados de CORS e CSP, por exemplo, poderiam ser corrigidos antes de cada publicação.

**e) Como a utilização de ferramentas como o OWASP ZAP contribui para a implementação de práticas DevSecOps?**

O ZAP pode ser integrado ao pipeline de integração contínua e executado a cada build ou deploy em ambiente de teste. Assim, o feedback de segurança chega ao time no mesmo ritmo do desenvolvimento, antes da merge ou da publicação. Aliado a SAST e SCA, ele amplia a cobertura da estratégia *Shift-Left*, transformando segurança em uma etapa corriqueira da entrega e não em uma auditoria tardia.

---

## 💡 Conclusão

A atividade demonstrou um fluxo completo de DAST em ambiente controlado: o Juice Shop foi disponibilizado em container, o ZAP percorreu a aplicação pela rede Docker e gerou relatórios HTML e JSON com os alertas encontrados. O Baseline Scan identificou problemas de configuração e cabeçalhos sem enviar ataques; o Full Scan acrescentou achados que dependiam de requisições ativas, como backup exposto e bypass de `403`. A leitura conjunta dos campos de risco, confiança, evidência e solução mostrou como separar alertas informativos de problemas que exigem atenção, e como esse tipo de verificação se encaixa em uma rotina DevSecOps.
