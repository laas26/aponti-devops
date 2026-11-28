# Prática: Imagem de Máquina Virtual na AWS com Packer e Ansible

> Construir uma imagem de máquina virtual personalizada com o Packer, configurar o Apache com um playbook Ansible, disponibilizar a imagem na AWS e iniciar uma instância a partir dela para validar a página HTML personalizada.

---

## 🎯 Objetivos de Aprendizagem

- Aplicar infraestrutura como código e infraestrutura imutável na nuvem.
- Configurar credenciais da AWS de forma segura, sem gravar segredos no repositório.
- Declarar a construção de uma AMI em um template Packer HCL2.
- Configurar o Apache com um playbook Ansible durante o build.
- Construir a imagem de máquina virtual na AWS.
- Criar uma instância EC2 a partir da imagem, liberar o acesso HTTP e validar a página.
- Remover os recursos temporários ao final para controlar custos.

---

## 🏗️ Arquitetura da Prática

```text
WSL 2 (Ubuntu)
  │
  ├── Packer: le o desafio.pkr.hcl e orquestra o build
  ├── AWS CLI: consulta a imagem e cria a instância final
  │
  └── AWS (região us-east-1)
        │
        ├── Instância temporária de build (EC2)
        │      └── Ansible instala o Apache e copia a página
        │
        ├── AMI gerada: ubuntu-apache-packer
        │
        └── Instância final (EC2, porta 80 liberada)
               └── IP público com a página HTML personalizada
```

- **Packer (builder `amazon-ebs`):** inicia uma instância temporária a partir do Ubuntu oficial, executa os provisionadores e grava o resultado como AMI. A instância temporária é encerrada automaticamente ao final do build.
- **Ansible:** executa dentro da instância de build, em modo local, e instala o Apache com a página personalizada.
- **Infraestrutura imutável:** a configuração fica gravada na AMI. A instância final nasce pronta, sem configuração manual posterior.

---

## 📁 Estrutura de Arquivos

```text
pratica-packer-vm-aws/
├── README.md
├── desafio.pkr.hcl   # template Packer HCL2 com comentários (provedor, AMI base, provisionadores)
├── apache.yml        # playbook Ansible (instala o Apache e copia a página)
├── index.html        # página HTML personalizada
└── evidencias/
    ├── 01-template-validado.png
    ├── 02-build-packer.png
    ├── 03-imagem-aws.png
    ├── 04-instancia-aws.png
    └── 05-apache-funcionando.png
```

---

## 🧰 Pré-requisitos

- Windows com **WSL 2** e distribuição **Ubuntu** instalada.
- **Packer** na versão atual (1.16.2 ou mais nova) e **Ansible** instalados no Ubuntu.
- **AWS CLI** instalado no Ubuntu.
- Conta AWS com credencial de acesso configurada no WSL.

> Nunca grave `access key`, `secret key`, tokens ou arquivos de credencial neste repositório. As credenciais ficam no arquivo `~/.aws/credentials` do WSL, gerado pelo `aws configure`, fora da pasta do projeto.

---

## 🚀 Passo a Passo da Prática

Todos os comandos são executados **dentro do Ubuntu (WSL 2)**, a partir da raiz do repositório:

```bash
cd modulo-terraform/pratica-packer-vm-aws
mkdir -p evidencias
```

### Passo 1: Preparação do ambiente e credenciais AWS

Confirme as ferramentas:

```bash
packer version
ansible --version
aws --version
```

Se o Packer ainda for a versão antiga do pacote do Ubuntu (v1.0.0), reinstale o binário oficial como feito na atividade anterior e confirme com `packer version`.

Configure a credencial da AWS gerada no IAM (usuário de laboratório, por exemplo `packer-lab`):

```bash
aws configure
```

Informe o Access Key ID, a Secret Access Key, a região `us-east-1` e o formato `json`.

Teste a credencial sem exibir segredos:

```bash
aws sts get-caller-identity
```

A saída deve mostrar o ID da conta e o ARN do usuário. Se mostrar erro de credencial, gere uma chave nova no IAM. A chave secreta antiga não pode ser recuperada pela AWS depois de criada.

Antes de iniciar recursos, crie um alerta de gastos no console em **Billing > Budgets**. Ao final da atividade, apague a chave de acesso criada no IAM.

### Passo 2: Conheça a configuração do Ansible

Leia o arquivo `apache.yml`. Ele atualiza o cache do apt, instala o pacote `apache2` e copia `/tmp/index.html` para `/var/www/html/index.html`.

Valide a sintaxe no host:

```bash
ansible-playbook --syntax-check apache.yml
```

### Passo 3: Conheça a configuração do Packer

Leia o arquivo `desafio.pkr.hcl`. Ele define o provedor AWS, a AMI base do Ubuntu 24.04 por filtro (dono oficial Canonical `099720109477`, sem ID fixo), o tipo de instância `t3.micro`, o usuário SSH `ubuntu`, as tags e os provisionadores de arquivo e shell.

Valide o template:

```bash
packer init .
packer validate desafio.pkr.hcl
```

Saída esperada: `The configuration is valid.`

Capture o terminal com a versão do Packer e a validação e salve como `evidencias\01-template-validado.png`.

### Passo 4: Construção da imagem na AWS

```bash
packer build desafio.pkr.hcl
```

O Packer inicia uma instância temporária EC2, instala o Ansible dentro dela, executa o playbook, grava a AMI e encerra a instância temporária. A primeira execução demora alguns minutos.

Ao final, o Packer informa o ID da AMI criada, no formato `ami-xxxxxxxxxxxxxxxxx`. **Anote esse ID**, ele será usado nos próximos passos.

Capture a saída final do build e salve como `evidencias\02-build-packer.png`.

### Passo 5: Verificação da imagem na AWS

Com o ID anotado (substitua `ami-XXXXXXXXXXXXXXXXX` pelo ID real):

```bash
aws ec2 describe-images --image-ids ami-XXXXXXXXXXXXXXXXX --region us-east-1
```

A saída deve mostrar a imagem com nome `ubuntu-apache-packer-...`, estado `available` e arquitetura `x86_64`. O mesmo resultado aparece no console em **EC2 > AMIs**, filtrando pelo nome da imagem.

Capture o terminal ou o console e salve como `evidencias\03-imagem-aws.png`.

### Passo 6: Criação da instância a partir da imagem

Crie um security group liberando apenas a porta HTTP:

```bash
aws ec2 create-security-group --group-name apache-packer-sg --description "Acesso HTTP ao Apache do laboratorio" --region us-east-1
aws ec2 authorize-security-group-ingress --group-id sg-XXXXXXXXXXXXXXXXX --protocol tcp --port 80 --cidr 0.0.0.0/0 --region us-east-1
```

Substitua `sg-XXXXXXXXXXXXXXXXX` pelo ID retornado na criação do grupo.

Inicie a instância a partir da AMI criada:

```bash
aws ec2 run-instances --image-id ami-XXXXXXXXXXXXXXXXX --instance-type t3.micro --security-group-ids sg-XXXXXXXXXXXXXXXXX --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=apache-packer}]" --region us-east-1
```

Aguarde a instância ficar em execução:

```bash
aws ec2 wait instance-running --instance-ids i-XXXXXXXXXXXXXXXXX --region us-east-1
aws ec2 describe-instances --instance-ids i-XXXXXXXXXXXXXXXXX --region us-east-1
```

Substitua `i-XXXXXXXXXXXXXXXXX` pelo ID retornado no `run-instances`.

Capture a saída do `describe-instances` mostrando a instância `running`, a AMI e o IP público, e salve como `evidencias\04-instancia-aws.png`.

### Passo 7: Validação do Apache

Descubra o IP público:

```bash
aws ec2 describe-instances --instance-ids i-XXXXXXXXXXXXXXXXX --query "Reservations[].Instances[].PublicIpAddress" --output text --region us-east-1
```

No WSL, teste com `curl`:

```bash
curl http://ENDERECO_PUBLICO
```

No navegador do Windows, acesse `http://ENDERECO_PUBLICO`. A página personalizada do `index.html` deve ser exibida.

Capture o navegador com a barra de endereço mostrando o IP público, ou o terminal com o `curl`, e salve como `evidencias\05-apache-funcionando.png`.

### Passo 8: Limpeza de custos e segurança

Encerre a instância (substitua o ID pelo seu):

```bash
aws ec2 terminate-instances --instance-ids i-XXXXXXXXXXXXXXXXX --region us-east-1
aws ec2 wait instance-terminated --instance-ids i-XXXXXXXXXXXXXXXXX --region us-east-1
```

Se não for mais utilizar a imagem, apague a AMI e o snapshot:

```bash
aws ec2 describe-images --image-ids ami-XXXXXXXXXXXXXXXXX --query "Images[].BlockDeviceMappings[].Ebs.SnapshotId" --output text --region us-east-1
aws ec2 deregister-image --image-id ami-XXXXXXXXXXXXXXXXX --region us-east-1
aws ec2 delete-snapshot --snapshot-id snap-XXXXXXXXXXXXXXXXX --region us-east-1
aws ec2 delete-security-group --group-id sg-XXXXXXXXXXXXXXXXX --region us-east-1
```

Por fim, apague a chave de acesso criada no IAM, no console AWS.

---

## 🧪 Comandos Úteis

| Objetivo | Comando |
| :--- | :--- |
| Testar credencial AWS | `aws sts get-caller-identity` |
| Validar o template | `packer validate desafio.pkr.hcl` |
| Construir a AMI | `packer build desafio.pkr.hcl` |
| Descrever a AMI | `aws ec2 describe-images --image-ids ami-...` |
| Criar a instância | `aws ec2 run-instances --image-id ami-...` |
| Ver o IP público | `aws ec2 describe-instances --instance-ids i-...` |
| Encerrar a instância | `aws ec2 terminate-instances --instance-ids i-...` |
| Apagar a AMI | `aws ec2 deregister-image --image-id ami-...` |

---

## 🛠️ Solução de Problemas

| Sintoma | Causa provável | Solução |
| :--- | :--- | :--- |
| `NoCredentialProviders` ou erro no `aws sts` | Credencial ausente ou inválida no WSL | Rode `aws configure` com uma chave nova gerada no IAM |
| `packer init` com erro de plugin | Plugin `amazon` não instalado | Rode `packer init .` na pasta da atividade |
| Nenhuma AMI encontrada no filtro | Região diferente da consultada ou filtro desatualizado | Confira a região no template e a lista de AMIs oficiais do Ubuntu naquela região |
| Build falha ao conectar via SSH | Instância ainda iniciando ou rede restrita | Rode o build novamente. O builder `amazon-ebs` usa instância temporária com acesso gerenciado pelo plugin |
| `E: Could not open lock file /var/lib/apt/lists/lock` | Provisioner `shell` executou `apt-get` sem `sudo` (usuário SSH `ubuntu`) | Use `sudo` nos comandos `apt-get` e `rm` do template, como em `desafio.pkr.hcl` |
| Instância não abre a página | Security group sem a porta 80 liberada | Confira a regra de ingress TCP 80 para `0.0.0.0/0` no security group da instância |
| `curl` com timeout para o IP público | Firewall ou Apache ainda não pronto | Aguarde a instância ficar `running` e teste de novo. Confira o security group |
| Custos inesperados | Recursos esquecidos ligados | Encerre a instância, apague AMI, snapshot e security group ao final |

---

## 📸 Evidências

| Evidência | Arquivo sugerido |
| :--- | :--- |
| Template validado pelo Packer | `01-template-validado.png` |
| Build concluído com a AMI criada | `02-build-packer.png` |
| Imagem disponível na AWS | `03-imagem-aws.png` |
| Instância executando a imagem | `04-instancia-aws.png` |
| Página HTML personalizada no ar | `05-apache-funcionando.png` |

Salve as capturas na pasta:

```text
modulo-terraform/pratica-packer-vm-aws/evidencias/
```

<details>
<summary>Clique para visualizar as capturas de tela</summary>

### Template validado
![Template validado](./evidencias/01-template-validado.png)

### Build do Packer
![Build](./evidencias/02-build-packer.png)

### Imagem na AWS
![Imagem AWS](./evidencias/03-imagem-aws.png)

### Instância na AWS
![Instância AWS](./evidencias/04-instancia-aws.png)

### Apache funcionando
![Apache](./evidencias/05-apache-funcionando.png)

</details>

---

## 💡 Conclusão

A prática demonstra a automação de imagens de infraestrutura na nuvem com Packer e Ansible. O template declarou o provedor, a AMI base e as etapas de provisionamento, o playbook instalou o Apache e copiou a página personalizada, e o resultado foi gravado como AMI reutilizável. A instância criada a partir dessa imagem nasceu pronta, com o servidor acessível pela porta 80 e a página esperada. A remoção dos recursos ao final mantém o ambiente limpo e sem custos desnecessários.
