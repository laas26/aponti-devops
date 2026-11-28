#!/usr/bin/env bash
# Gera eventos SSH controlados na máquina monitorada (WSL2 Ubuntu) para o laboratório Wazuh.
set +e

echo "[1] Tentativa com usuário inexistente"
sshpass -p 'senha_errada' ssh -o StrictHostKeyChecking=no \
  -o PreferredAuthentications=password -o PubkeyAuthentication=no \
  usuario_inexistente@127.0.0.1 exit 2>&1 | tail -n 2

echo "[2] 10 tentativas com senha errada para labuser"
for i in $(seq 1 10); do
  sshpass -p 'senha_errada' ssh -o StrictHostKeyChecking=no \
    -o PreferredAuthentications=password -o PubkeyAuthentication=no \
    labuser@127.0.0.1 exit >/dev/null 2>&1
  sleep 1
done

echo "[3] Autenticação bem-sucedida como labuser"
sshpass -p 'SenhaLab123' ssh -o StrictHostKeyChecking=no \
  -o PreferredAuthentications=password -o PubkeyAuthentication=no \
  labuser@127.0.0.1 'whoami; hostname' 2>&1 | tail -n 3

echo "[4] Registros gerados em /var/log/auth.log"
grep 'Failed password\|Accepted password\|Invalid user' /var/log/auth.log | tail -n 22
