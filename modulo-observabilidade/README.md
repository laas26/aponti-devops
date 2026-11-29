# Módulo Observabilidade

Este módulo reúne as práticas, automações e documentações referentes ao aprendizado de **Observabilidade, gerenciamento centralizado de logs e análise de eventos** em ambientes DevOps.

---

## 🎯 Objetivos Gerais do Módulo

- Compreender por que logs isolados em cada container não sustentam operação em produção.
- Entender o fluxo de observabilidade: **coleta → processamento → armazenamento → indexação → visualização**.
- Implementar uma stack de logs centralizada com **Elasticsearch**, **Logstash** e **Kibana**.
- Aplicar **parsing e enriquecimento** de logs com pipelines do Logstash.
- Construir **consultas, filtros e visualizações** para investigar incidentes.
- Consolidar indicadores em **dashboards** reutilizáveis.

---

## 🛠️ Tecnologias e Ferramentas

- **Elastic Stack (ELK)**: Elasticsearch, Logstash, Filebeat e Kibana
- **Wazuh**: Manager, Indexer, Dashboard e Agent (detecção e análise de alertas)
- **Prometheus e Alertmanager**: coleta de métricas, PromQL e gerenciamento de alertas
- **Windows Exporter**: exposição de métricas do Windows
- **Docker Engine / Docker Compose**
- **Linguagem de consulta KQL** (Kibana Query Language)
- **Grok** (parsing de logs no Logstash)
- **GitHub Actions** (`.github/workflows/`)

---

## 📚 Índice de Atividades Práticas

| Item | Atividade | Descrição / Tecnologia | Status |
| :---: | :--- | :--- | :---: |
| **01** | **[Gerenciamento Centralizado de Logs com Elastic Stack (ELK)](./pratica-elk-logs/README.md)** | Ingestão de log de aplicação web pelo **Logstash**, indexação no **Elasticsearch** e análise no **Kibana**, com visualizações por nível de severidade. | ✅ Concluído |
| **02** | **[Monitoramento SIEM com Wazuh](./pratica-siem-wazuh/README.md)** | Agente Wazuh em WSL2 coletando logs de autenticação SSH, regras de detecção e análise de alertas no **Threat Hunting**. | ✅ Concluído |
| **03** | **[Monitoramento de CPU com Prometheus e Alertmanager](./pratica-prometheus-alertmanager/README.md)** | **Windows Exporter** coletando métricas de CPU, consultas **PromQL**, regra `HighCPUUsage` e alerta recebido no **Alertmanager**. | ✅ Concluído |
| **04** | **[Centralização e Análise de Logs com Filebeat](./aula-37-logs/README.md)** | Logs de acesso do **Nginx** coletados pelo **Filebeat**, indexados no **Elasticsearch** e consultados no **Discover** do **Kibana**. | ✅ Concluído |

<!-- Novas atividades práticas serão adicionadas neste índice conforme o avanço do curso -->

---

## 🧭 Por que logs centralizados?

Em um ambiente com vários containers, cada serviço grava o seu próprio log. Isso cria três problemas imediatos: o log desaparece quando o container é recriado, cada serviço tem um formato diferente e investigar um incidente exige entrar container por container.

A centralização resolve isso separando responsabilidades: um agente coleta, um pipeline normaliza, um armazenamento indexa e uma interface consulta. É essa separação que torna possível responder perguntas como *"quantos erros tivemos na última hora e em qual serviço?"* sem abrir terminal em cada nó.
