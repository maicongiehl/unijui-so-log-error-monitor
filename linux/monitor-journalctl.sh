#!/bin/bash

# 1. Configuração
set -euo pipefail

PROJECT_DIR="$HOME/unijui/quarto-semestre/sistemas-operacionais/estudos-independentes-iv/unijui-so-log-error-monitor/linux/out"
mkdir -p "$PROJECT_DIR"

CURSOR_FILE="/var/tmp/log_monitor_journal.cursor"
SUMMARY_FILE="$PROJECT_DIR/log_error_summary.md"
HOSTNAME=$(hostname -f 2>/dev/null || hostname)
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# 2. Captura de logs de erro via journalctl (leitura incremental)
# Se houver cursor, lê apenas novos erros, se não pega os últimos 15 min.
if [ -f "$CURSOR_FILE" ]; then
    LOG_OUTPUT=$(journalctl -p err -o cat --cursor-file="$CURSOR_FILE" --no-pager 2>/dev/null || true)
else
    LOG_OUTPUT=$(journalctl -p err -o cat --since "15 minutes ago" --cursor-file="$CURSOR_FILE" --no-pager 2>/dev/null || true)
fi

# 3. Se não houver novos erros, encerra silenciosamente
if [ -z "$LOG_OUTPUT" ]; then
    echo "[$TIMESTAMP] Nenhum novo erro detectado no servidor $HOSTNAME."
    exit 0
fi

# 4. Conta o número total de erros recentes
TOTAL_ERRORS=$(echo "$LOG_OUTPUT" | wc -l)

# 5. Geração do Relatório Markdown ---
cat << EOF > "$SUMMARY_FILE"
# ⚠️ Resumo Automatizado de Erros - Linux
- **Servidor:** \`$HOSTNAME\`
- **Data/Hora:** $TIMESTAMP
- **Total de Erros no Período:** $TOTAL_ERRORS

---

### 📋 Ocorrências Deduplicadas (Top Falhas)

| Ocorrências | Mensagem de Erro |
| :---: | :--- |
EOF

# 6. Deduplica os erros, ordena por frequência e gera a tabela em Markdown.
# Trata o caractere '|' para não quebrar a formatação das colunas do relatório.
echo "$LOG_OUTPUT" | sort | uniq -c | sort -nr | while read -r count msg; do
    safe_msg=$(echo "$msg" | sed 's/|/\\|/g')
    echo "| **$count** | \`$safe_msg\` |" >> "$SUMMARY_FILE"
done

cat << EOF >> "$SUMMARY_FILE"

---
*Relatório gerado automaticamente por \`unijui-so-log-error-monitor/linux/monitor-journalctl.sh\`*
EOF