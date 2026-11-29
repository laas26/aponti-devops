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

> O enunciado sugere `C:\prometheus-lab`. Aqui os mesmos arquivos ficam versionados na pasta da prática, dentro do repositório.

---

## 🧰 Pré-requisitos

- Windows 10 ou 11 com **Docker Desktop** em funcionamento.
- **PowerShell** disponível e permissão para instalar aplicações no sistema.
- Conexão com a internet para baixar o instalador e as imagens Docker.

---

## 🚀 Passo a Passo da Prática

Todos os comandos abaixo são executados no **PowerShell do Windows**, salvo indicação contrária.

### Passo 1: Instalação do Windows Exporter

1. Acesse https://github.com/prometheus-community/windows_exporter/releases.
2. Baixe o instalador MSI compatível com a arquitetura do Windows (`amd64` na maioria dos casos).
3. Execute a instalação mantendo as configurações padrão.

Verifique o serviço e o endpoint:

```powershell
Get-Service windows_exporter
Invoke-WebRequest http://localhost:9182/metrics -UseBasicParsing
```

O esperado é `StatusCode: 200`. Capture o PowerShell mostrando o serviço `Running` e o retorno HTTP 200, e salve como `evidencias\01-windows-exporter-http200.png`.

### Passo 2: Subir o ambiente Docker

A partir da raiz do repositório, entre na pasta da prática:

```powershell
cd modulo-observabilidade\pratica-prometheus-alertmanager
docker compose up -d
docker compose ps
```

Acesse:

- Prometheus: http://localhost:9090
- Targets: http://localhost:9090/targets
- Alertmanager: http://localhost:9093

Em **Targets**, os dois alvos `prometheus:9090` e `host.docker.internal:9182` devem aparecer como `UP`. Capture a página e salve como `evidencias\02-targets-up.png`.

### Passo 3: Consultas com PromQL

No campo de consulta do Prometheus, execute:

```promql
up
```

```promql
up{job="windows"}
```

```promql
count by (__name__) ({job="windows", __name__=~".*cpu.*"})
```

E a consulta de utilização percentual da CPU:

```promql
100 * (1 - avg by (instance) (
  rate(windows_cpu_time_seconds_total{mode="idle"}[5m])
))
```

Capture o gráfico ou a tabela com o percentual de CPU e salve como `evidencias\03-consulta-promql-cpu.png`.

### Passo 4: Carregar a regra de alerta

O arquivo `prometheus\alerts.yml` já está pronto, com a regra `HighCPUUsage` acima de 80% por `1m`. Reinicie o Prometheus para carregá-lo:

```powershell
docker compose restart prometheus
```

Acesse http://localhost:9090/rules e confirme que `HighCPUUsage` aparece carregada. Capture e salve como `evidencias\04-regra-highcpuusage.png`.

### Passo 5: Simular sobrecarga e acompanhar o alerta

No PowerShell, inicie oito jobs de carga de CPU:

```powershell
$jobs = 1..8 | ForEach-Object {
    Start-Job -ScriptBlock {
        while ($true) {
            [Math]::Sqrt((Get-Random -Minimum 1 -Maximum 1000000)) | Out-Null
        }
    }
}
```

Acompanhe http://localhost:9090/alerts. O alerta passa por:

- **INACTIVE:** condição ainda não satisfeita;
- **PENDING:** condição já identificada, mas sem o tempo configurado;
- **FIRING:** condição persistiu por 1 minuto e o alerta foi disparado.

Capture o alerta em `FIRING` e salve como `evidencias\05-alerta-firing.png`. Depois acesse http://localhost:9093 e confirme o recebimento de `HighCPUUsage`. Capture e salve como `evidencias\06-alertmanager-recebido.png`.

> A consulta usa janela de 5 minutos e a regra exige 1 minuto de persistência, então o disparo pode levar alguns minutos.

### Passo 6: Encerramento e recuperação

Interrompa os jobs de carga:

```powershell
Get-Job | Stop-Job
Get-Job | Remove-Job
```

Aguarde a CPU normalizar e confirme que o alerta volta para `INACTIVE` no Prometheus e no Alertmanager. Ao final, derrube os serviços:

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
<summary>Clique para visualizar as capturas de tela</summary>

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
