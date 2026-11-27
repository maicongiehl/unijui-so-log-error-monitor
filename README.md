# Automação de Monitoramento de Logs no Windows e Linux

Este repositório reúne rotinas automatizadas desenvolvidas em Shell Script e PowerShell para triagem, filtragem e geração de relatórios sintéticos de logs em ambientes operacionais heterogêneos. O objetivo central da solução é eliminar a inspeção manual reativa, descartando ruídos informativos de rotina para entregar resumos consolidados diretamente aos administradores de sistemas.

---

## 1. Estrutura de Arquivos do Repositório

A organização do código fonte segue uma separação por ambiente operacional, permitindo a execução modular e independente das rotinas de auditoria e teste:

* **`linux/monitor-journalctl.sh`**: Script em Shell Script para monitoramento incremental do diário do sistema Linux (`journalctl`), realizando deduplicação de falhas e exportação de resumos em Markdown.
* **`linux/generate-test-error.sh`**: Script em Shell Script para injeção controlada de logs sintéticos (erros, alertas de alta severidade, ruídos e mensagens com caracteres especiais) com a finalidade de homologar a rotina de triagem.
* **`windows/monitoramento-logs.ps1`**: Script em PowerShell para auditoria dos registros do Windows (*Event Log*), cobrindo análise quantitativa de eventos críticos e de erro nas últimas 8 horas.

---

## 2. Módulo Linux

O módulo Linux implementa uma estratégia de leitura incremental baseada no utilitário nativo `journalctl`, assegurando que o sistema processe apenas eventos inéditos desde a última verificação.

### 2.1 Coleta Incremental e Deduplicação (`linux/monitor-journalctl.sh`)

O script de monitoramento do Linux gerencia o ciclo de inspeção de logs de acordo com as seguintes etapas operacionais:

1. **Inicialização e Diretórios**: Executa com o modo estrito ativo (`set -euo pipefail`), salvando a saída no diretório do projeto (`$HOME/unijui/quarto-semestre/sistemas-operacionais/estudos-independentes-iv/unijui-so-log-error-monitor/linux/out`) e utilizando o arquivo de cursor `/var/tmp/log_monitor_journal.cursor`.
2. **Consulta Incremental via `journalctl`**:  
  * **Com Cursor Registrado**: Caso o arquivo `$CURSOR_FILE` exista, o script executa `journalctl -p err -o cat --cursor-file="$CURSOR_FILE" --no-pager 2&gt;/dev/null || true`, lendo exclusivamente os novos erros registrados a partir da posição salva.
  * **Primeira Execução**: Se o arquivo de cursor não for encontrado, consulta os erros dos últimos 15 minutos (`--since "15 minutes ago"`).
3. **Tratamento de Ausência de Falhas**: Se a variável `$LOG_OUTPUT` estiver vazia, o script imprime a mensagem `Nenhum novo erro detectado no servidor $HOSTNAME.` no terminal e encerra com código `0`.
4. **Deduplicação e Sanitização**:  
  * Contabiliza o número total de ocorrências recentes com `wc -l`.
  * Agrupa e ordena as mensagens pela frequência por meio da pipeline `sort | uniq -c | sort -nr`.
  * Substitui eventuais caracteres de barra vertical (`|`) por `\|` via `sed 's/|/\\|/g'` para impedir a quebra da estrutura de colunas da tabela Markdown.
5. **Emissão do Relatório**: Escreve o resultado no arquivo `$PROJECT_DIR/log_error_summary.md` com o cabeçalho `# ⚠️ Resumo Automatizado de Erros - Linux`, incluindo nome do servidor (`$HOSTNAME`), data/hora (`$TIMESTAMP`), total de erros e a tabela ordenada das principais falhas.

### 2.2 Gerador de Logs de Teste (`linux/generate-test-error.sh`)

Para certificar que o script de monitoramento filtre corretamente o ruído e formate os erros sem falhas, a rotina de teste dispara diversos cenários de log usando o utilitário `logger`:

* **Rajada de Erros Repetidos (Validação de Deduplicação)**: Dispara 15 falhas idênticas de Nginx (`user.err` com status `504 Gateway Timeout na conexão com o backend 10.0.0.5:8080`) e 5 erros de autenticação no PostgreSQL (`user.err` com a mensagem `FATAL - Password authentication failed for user 'admin'`).
* **Erros de Alta Severidade**: Emite um evento de falta de memória (`user.err` com `Out of Memory (OOM-killer): Processo 94812 (java) finalizado.`), alerta crítico de disco (`user.crit` informando que `/var/log` ultrapassou 95%) e alerta emergencial de hardware (`user.emerg` apontando superaquecimento de CPU 0 acima de 92°C).
* **Validação de Caracteres Especiais**: Envia um log do serviço `auth-service` contendo pipes (`Token de sessão inválido | Usuário: maicongiehl | IP: 192.168.1.100`) para homologar a regra de sanitização `sed`.
* **Injeção de Ruídos Informativos**: Gera 20 eventos não críticos de níveis `user.info` (`systemd` informando sincronização concluída) e `user.debug` (`cron-job` verificando `STATUS_CODE=200`), comprovando que a consulta `-p err` ignora esses registros.

---

## 3. Módulo Windows

O módulo Windows atua sobre os registros do *Event Log* através do PowerShell, monitorando o estado dos serviços essenciais e notificando falhas operacionais recentes.

### 3.1 Auditoria e Classificação de Eventos (`windows/monitoramento-logs.ps1`)

O script PowerShell realiza a verificação de integridade do ambiente Windows por meio dos seguintes passos:

1. **Gestão do Diretório de Logs**: Configura o caminho do repositório em `C:\Users\cauam\OneDrive\Documentos\TrabalhoSO\monitoramento_logs\logs` e cria a pasta de logs caso ela ainda não exista no sistema.
2. **Janela Temporal e Filtros de Severidade**: Define a janela de busca para as últimas 8 horas (`(Get-Date).AddHours(-8)`). O cmdlet `Get-WinEvent` filtra os logs de `System` e `Application` buscando ocorrências nos níveis `1` (Crítico) e `2` (Erro).
3. **Análise Quantitativa e Agrupamento**:  
  * Contabiliza o número total de eventos de Nível 1 (`$TotalCriticos`) e Nível 2 (`$TotalErros`), calculando o somatório de falhas relevantes (`$TotalGeral`).
  * Agrupa os eventos pela propriedade `ProviderName`, ranqueando os 5 principais provedores com maior quantidade de erros (`Top 5`).
4. **Detalhamento das Ocorrências Recentes**: Extrai as 5 últimas ocorrências, recuperando o horário (`dd/MM HH:mm:ss`), o log de origem, a ID do evento, o nome do provedor e encurtando mensagens longas para 87 caracteres acompanhados de reticências (`...`) quando ultrapassam 90 caracteres.
5. **Classificação do Status do Ambiente**:  
  * `ALERTA CRÍTICO: falhas graves detectadas!` (caso haja pelo menos 1 evento de nível 1).
  * `ATENÇÃO: erros operacionais identificados.` (caso haja eventos de nível 2, sem eventos críticos).
  * `Situação normal: nenhum erro relevante.` (quando não são identificadas falhas no período).
6. **Exportação do Relatório**: Constrói um relatório formatado em bloco de texto com os dados do computador (`$env:COMPUTERNAME`), usuário (`$env:USERNAME`), resumo quantitativo, Top 5 fontes e últimos eventos. O resultado é exibido no terminal via `Write-Host` e anexado em UTF-8 ao arquivo `monitor_erros_windows.log` através do `Add-Content`.

---

## 5. Instruções de Execução

### No Linux

1. Conceda permissão de execução aos scripts da pasta `linux`:  
```  
chmod +x linux/generate-test-error.sh linux/monitor-journalctl.sh  
```
2. (Opcional) Gere carga de testes para validação:  
```  
./linux/generate-test-error.sh  
```
3. Execute a rotina de monitoramento:  
```  
./linux/monitor-journalctl.sh  
```
4. Inspecione o arquivo gerado no diretório de saída:  
```  
cat linux/out/log_error_summary.md  
```

### No Windows

1. Inicie o console do PowerShell como Administrador.
2. Execute o script de monitoramento:  
```  
.\windows\monitoramento-logs.ps1  
```
3. Verifique o resultado exibido na tela ou consulte o arquivo de log gravado em disco.