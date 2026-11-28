# Desafio: imagem de maquina virtual na AWS com Packer e Ansible.
# Este arquivo nao contem credenciais. O Packer usa a cadeia padrao de
# credenciais da AWS (arquivo ~/.aws/credentials gerado pelo aws configure,
# variaveis de ambiente ou papel IAM). Nunca grave chaves neste repositorio.

packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = "~> 1.2"
    }
  }
}

# Regiao da AWS onde a imagem e a instancia temporaria serao criadas.
variable "region" {
  type    = string
  default = "us-east-1"
}

# Tipo da instancia temporaria usada no build e indicada para a instancia final.
# t3.micro e elegivel ao Free Tier em varias regioes. Confira a elegibilidade
# na sua conta e na regiao escolhida antes de iniciar.
variable "instance_type" {
  type    = string
  default = "t3.micro"
}

# Builder amazon-ebs: inicia uma instancia EC2 temporaria a partir da AMI
# Ubuntu, executa os provisionadores via SSH e grava o resultado como AMI.
# Depois do build, a instancia temporaria e encerrada automaticamente.
source "amazon-ebs" "ubuntu" {
  # Filtro da AMI base oficial do Ubuntu 24.04 LTS (Canonical),
  # em vez de um ID fixo que pode ficar desatualizado.
  source_ami_filter {
    filters = {
      "name"                = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
      "architecture"        = "x86_64"
      "virtualization-type" = "hvm"
    }
    owners      = ["099720109477"]
    most_recent = true
  }

  instance_type = var.instance_type
  region        = var.region
  ssh_username  = "ubuntu"

  # Nome da AMI gerada pelo build, com data e hora para nao repetir nomes.
  ami_name = "ubuntu-apache-packer-{{timestamp}}"

  # Tags aplicadas a AMI e aos volumes criados no build.
  tags = {
    Name    = "ubuntu-apache-packer"
    Project = "iac-imutavel"
    Source  = "packer"
  }
}

build {
  name    = "ubuntu-apache-aws"
  sources = ["source.amazon-ebs.ubuntu"]

  # Copia o playbook Ansible para dentro da instancia de build.
  provisioner "file" {
    source      = "apache.yml"
    destination = "/tmp/apache.yml"
  }

  # Copia a pagina HTML personalizada para dentro da instancia de build.
  provisioner "file" {
    source      = "index.html"
    destination = "/tmp/index.html"
  }

  # Instala o Ansible na instancia e executa o playbook em modo local.
  # O playbook instala o Apache e copia a pagina para /var/www/html.
  provisioner "shell" {
    environment_vars = [
      "DEBIAN_FRONTEND=noninteractive"
    ]
    inline = [
      "sudo apt-get update",
      "sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y ansible",
      "ansible-playbook -i localhost, -c local /tmp/apache.yml",
      "sudo apt-get clean",
      "sudo rm -rf /var/lib/apt/lists/* /tmp/apache.yml /tmp/index.html"
    ]
  }
}
