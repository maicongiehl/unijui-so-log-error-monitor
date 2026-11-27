#!/bin/bash
# ==============================================================================
# Repositório: unijui-so-log-error-monitor
# Arquivo: linux/generate-test-errors.sh
# Descrição: Gerador de logs de teste (erros, alertas e ruídos) para
#              validação da triagem e deduplicação no Linux.
# ==============================================================================

set -euo pipefail

echo "🚀 Disparando eventos de log de teste no sistema..."

# 1. Rajada de erros repetidos (Valida a DEDUPLICAÇÃO de falhas idênticas)
echo "  [1/4] Simulando 15 falhas repetidas no Nginx..."
for i in {1..15}; do
    logger -p user.err -t "nginx" "Falha 504 Gateway Timeout na conexão com o backend 10.0.0.5:8080"
done

# 2. Erros repetidos de aplicação (Valida deduplicação com PIDs dinâmicos)
echo "  [2/4] Simulando 5 falhas de autenticação no banco..."
for i in {1..5}; do
    logger -p user.err -t "app-financeiro" "Falha no PostgreSQL: FATAL - Password authentication failed for user 'admin'"
done

# 3. Erros pontuais e de alta severidade (Valida captura de CRITICAL / EMERGENCY)
echo "  [3/4] Simulando falhas críticas isoladas..."
logger -p user.err -t "kernel-mock" "Out of Memory (OOM-killer): Processo 94812 (java) finalizado."
logger -p user.crit -t "disk-monitor" "CRITICAL: Espaço em disco em /var/log ultrapassou 95%."
logger -p user.emerg -t "hardware-health" "EMERGENCY: Superaquecimento na CPU 0 (Temperatura > 92°C)."

# 4. Erros com caracteres especiais (Valida se o pipe '|' não quebra a tabela Markdown)
logger -p user.err -t "auth-service" "Token de sessão inválido | Usuário: maicongiehl | IP: 192.168.1.100"

# 5. Ruídos de Log (INFO e DEBUG) -> NÃO devem aparecer no relatório final!
echo "  [4/4] Gerando ruídos informativos (INFO/DEBUG)..."
for i in {1..20}; do
    logger -p user.info -t "systemd" "Sincronização de rotina concluída com sucesso."
    logger -p user.debug -t "cron-job" "Variavel STATUS_CODE=200 verificada."
done

echo ""
echo "✅ Logs gerados com sucesso! Agora rode o script de monitoramento para conferir a triagem."