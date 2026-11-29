# Prática: Monitoramento de CPU com Prometheus, Alertmanager e Windows Exporter

> Monitorar a CPU do Windows com o Windows Exporter, coletar as métricas no Prometheus, consultar com PromQL, criar a regra `HighCPUUsage` e acompanhar o ciclo do alerta no Alertmanager.

---

## 🎯 Objetivos de Aprendizagem

- Entender a arquitetura de monitoramento do Prometheus: coleta, armazenamento, avaliação de regras e notificação.
- Instalar e verificar o Windows Exporter no Windows.
- Integrar o Windows Exporter ao Prometheus pelo endereço `host.docker.internal:9182`.
- Consultar métricas com PromQL e calcular a utilização percentual da CPU.
- Criar uma regra de alerta com limite de 80% e persistência de 1 minuto.
- Diferenciar os estados `INACTIVE`, `PENDING` e `FIRING`.
- Verificar o recebimento do alerta no Alertmanager.
- Encerrar a carga e acompanhar a resolução do alerta.

---

## 🏗️ Arquitetura da Prática

```text
Windows 10/11
  └── windows_exporter (porta 9182)
         ↑ scrape via host.docker.internal
Docker Desktop
  ├── Prometheus (porta 9090)
  │      ├── consultas PromQL
  │      └── avalia alerts.yml
  └── Alertmanager (porta 9093)
         └── recebe HighCPUUsage
```

- **Windows Exporter:** expõe as métricas do sistema operacional no endpoint `/metrics`.
- **Prometheus:** faz o scrape a cada 15 segundos, guarda as séries temporais e avalia as regras.
- **Alertmanager:** recebe os alertas disparados pelo Prometheus. Nesta prática não há notificação externa.

---

## 📁 Estrutura de Arquivos

```text
pratica-prometheus-alertmanager/
├── README.md
├── docker-compose.yml       # Prometheus e Alertmanager
├── prometheus/
│   ├── prometheus.yml       # scrape, rule_files e alerting
│   └── alerts.yml           # regra HighCPUUsage
├── alertmanager/
│   └── alertmanager.yml     # receptor padrão
└── evidencias/
    ├── 01-windows-exporter-http200.png
    ├── 02-targets-up.png
    ├── 03-consulta-promql-cpu.png
    ├── 04-regra-highcpuusage.png
    ├── 05-alerta-firing.png
    └── 06-alertmanager-recebido.png
```

> O enunciado sugere `C:\prometheus-lab`. Os arquivos desta atividade foram organizados na pasta da prática, dentro do repositório.

---

## 🧰 Pré-requisitos

- Windows 10 ou 11 com **Docker Desktop** em funcionamento.
- **PowerShell** disponível e permissão para instalar aplicações no sistema.
- Conexão com a internet para baixar o instalador e as imagens Docker.

---

## 🚀 Passo a Passo da Prática

Os comandos abaixo foram executados no **PowerShell do Windows**, salvo indicação contrária.

### Passo 1: Instalação do Windows Exporter

O instalador MSI do Windows Exporter foi obtido no repositório oficial e executado mantendo as configurações padrão. Depois, o serviço e o endpoint foram verificados:

```powershell
Get-Service windows_exporter
Invoke-WebRequest http://localhost:9182/metrics -UseBasicParsing
```

O serviço apareceu como `Running` e o endpoint respondeu com `StatusCode: 200`, conforme a evidência 01.

### Passo 2: Subir o ambiente Docker

A stack foi iniciada a partir da raiz do repositório:

```powershell
cd modulo-observabilidade\pratica-prometheus-alertmanager
docker compose up -d
docker compose ps
```

As interfaces utilizadas foram:

- Prometheus: http://localhost:9090
- Targets: http://localhost:9090/targets
- Alertmanager: http://localhost:9093

Na página de **Targets**, os dois alvos `prometheus:9090` e `host.docker.internal:9182` apareceram como `UP`, registrado na evidência 02.

### Passo 3: Consultas com PromQL

Foram executadas as seguintes consultas no campo do Prometheus:

```promql
up
```

```promql
up{job="windows"}
```

```promql
count by (__name__) ({job="windows", __name__=~".*cpu.*"})
```

A consulta de utilização percentual da CPU foi:

```promql
100 * (1 - avg by (instance) (
  rate(windows_cpu_time_seconds_total{mode="idle"}[5m])
))
```

O resultado com o percentual de CPU está na evidência 03.

### Passo 4: Carregar a regra de alerta

A regra `HighCPUUsage`, com limite de 80% por `1m`, foi configurada em `prometheus\alerts.yml` e carregada com o reinício do Prometheus:

```powershell
docker compose restart prometheus
```

Em http://localhost:9090/rules, a regra apareceu carregada, conforme a evidência 04.

### Passo 5: Simular sobrecarga e acompanhar o alerta

No PowerShell, oito jobs de carga de CPU foram iniciados:

```powershell
$jobs = 1..8 | ForEach-Object {
    Start-Job -ScriptBlock {
        while ($true) {
            [Math]::Sqrt((Get-Random -Minimum 1 -Maximum 1000000)) | Out-Null
        }
    }
}
```

O alerta foi acompanhado em http://localhost:9090/alerts e passou pelos estados:

- **INACTIVE:** condição ainda não satisfeita;
- **PENDING:** condição identificada, mas sem o tempo configurado;
- **FIRING:** condição persistiu por 1 minuto e o alerta foi disparado.

O estado `FIRING` está na evidência 05. O recebimento de `HighCPUUsage` no Alertmanager está na evidência 06.

> A consulta usa janela de 5 minutos e a regra exige 1 minuto de persistência, por isso o disparo levou alguns minutos.

### Passo 6: Encerramento e recuperação

Os jobs de carga foram interrompidos:

```powershell
Get-Job | Stop-Job
Get-Job | Remove-Job
```

Após a normalização da CPU, o alerta voltou para `INACTIVE` no Prometheus e no Alertmanager. Ao final, os serviços foram derrubados:

```powershell
docker compose down
```

---

## 📸 Evidências

| Evidência | Arquivo |
| :--- | :--- |
| Windows Exporter com HTTP 200 | `01-windows-exporter-http200.png` |
| Targets do Prometheus em `UP` | `02-targets-up.png` |
| Consulta PromQL de CPU | `03-consulta-promql-cpu.png` |
| Regra `HighCPUUsage` carregada | `04-regra-highcpuusage.png` |
| Alerta em estado `FIRING` | `05-alerta-firing.png` |
| Alerta recebido no Alertmanager | `06-alertmanager-recebido.png` |

<details>
<summary>Clique para visualizar as capturas registradas</summary>

### Windows Exporter HTTP 200
![Windows Exporter](./evidencias/01-windows-exporter-http200.png)

### Targets UP
![Targets](./evidencias/02-targets-up.png)

### Consulta PromQL de CPU
![PromQL](./evidencias/03-consulta-promql-cpu.png)

### Regra carregada
![Regra](./evidencias/04-regra-highcpuusage.png)

### Alerta FIRING
![Firing](./evidencias/05-alerta-firing.png)

### Alerta no Alertmanager
![Alertmanager](./evidencias/06-alertmanager-recebido.png)

</details>

---

## 📝 Questões de Fixação

1. **Função do Windows Exporter:** expor as métricas do Windows no endpoint `localhost:9182/metrics` para o Prometheus coletar.
2. **Responsabilidade do Prometheus:** fazer o scrape dos targets, armazenar as séries temporais, avaliar regras e enviar alertas ao Alertmanager.
3. **Valor `1` na consulta `up`:** o target respondeu ao scrape e está disponível; `0` indica falha.
4. **Função de `rate()`:** calcula a taxa por segundo de um contador crescente no intervalo informado, tratando reinícios do contador. Aqui transforma o tempo ocioso acumulado em utilização.
5. **PENDING x FIRING:** em PENDING a condição é verdadeira, mas ainda não completou o tempo do `for`; em FIRING o tempo foi cumprido e o alerta foi enviado.
6. **`for: 1m`:** evita alertas por picos momentâneos, exigindo que a condição permaneça verdadeira por um minuto contínuo.
7. **Prometheus x Alertmanager:** o Prometheus detecta e avalia a condição; o Alertmanager recebe, agrupa, deduplica, roteia e acompanha a resolução dos alertas.
8. **Importância de monitorar CPU:** identifica saturação e gargalos, antecipa falhas, auxilia no dimensionamento e protege a disponibilidade dos serviços.

---

## 💡 Conclusão

A prática integrou Windows Exporter, Prometheus e Alertmanager em um fluxo completo de monitoramento: coleta de métricas, consulta com PromQL, regra de alerta e disparo após sobrecarga. O acompanhamento dos estados `PENDING` e `FIRING` mostra como o parâmetro `for` reduz falsos positivos, enquanto o Alertmanager centraliza o recebimento dos alertas. A remoção dos jobs de carga e dos containers encerra o ambiente sem deixar recursos consumindo CPU.
