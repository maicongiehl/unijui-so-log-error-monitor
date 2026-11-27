# Define o diretório e onde o Log será armazenado.
$PastaLogs = "C:\Users\cauam\OneDrive\Documentos\TrabalhoSO\monitoramento_logs\logs"
$Log = "$PastaLogs\monitor_erros_windows.log"

# Verifica a existência do diretório.
if (-not (Test-Path -Path $PastaLogs)) {
    New-Item -ItemType Directory -Path $PastaLogs -Force | Out-Null
}

# Registra a data/hora atual e define a janela de busca.
$Data = Get-Date -Format "dd/MM/yyyy HH:mm:ss"
$InicioPeriodo = (Get-Date).AddHours(-8)

# Filtra eventos relevantes.
# Level 1 = Crítico | Level 2 = Erro.
$Filtro = @{
    LogName   = @('System', 'Application')
    Level     = @(1, 2)
    StartTime = $InicioPeriodo
}

# Extrai os registros utilizando o cmdlet do Get-WinEvent.
$Eventos = Get-WinEvent -FilterHashtable $Filtro -ErrorAction SilentlyContinue

# Contabiliza o total de ocorrências por cada nível.
$TotalCriticos = ($Eventos | Where-Object { $_.Level -eq 1 }).Count
$TotalErros    = ($Eventos | Where-Object { $_.Level -eq 2 }).Count
$TotalGeral    = $Eventos.Count

# Agrupa por fonte/serviço para identificar falhas recorrentes no resumo.
$TopFontes = $Eventos |
    Group-Object -Property ProviderName |
    Sort-Object -Property Count -Descending |
    Select-Object -First 5

$ResumoFontes = if ($TopFontes) {
    ($TopFontes | ForEach-Object { "- $($_.Name): $($_.Count) ocorrência(s)" }) -join "`r`n"
} else {
    "Nenhuma falha crítica ou erro registrado nas últimas 24 horas."
}

# Seleciona os 5 eventos mais recentes.
$UltimosEventos = $Eventos | Select-Object -First 5

$DetalhesRecentes = if ($UltimosEventos) {
    ($UltimosEventos | ForEach-Object {
        $HoraEvento = $_.TimeCreated.ToString("dd/MM HH:mm:ss")
        $MensagemCurta = ($_.Message -split "`r?`n")[0]
        if ($MensagemCurta.Length -gt 90) {
            $MensagemCurta = $MensagemCurta.Substring(0, 87) + "..."
        }
        "[$HoraEvento] [$($_.LogName)] ID $($_.Id) ($($_.ProviderName)): $MensagemCurta"
    }) -join "`r`n"
} else {
    "Sem registros recentes para exibir."
}

# Define o status geral do ambiente com base nos eventos encontrados.
$StatusAmbiente = if ($TotalCriticos -gt 0) {
    "ALERTA CRÍTICO: falhas graves detectadas!"
} elseif ($TotalErros -gt 0) {
    "ATENÇÃO: erros operacionais identificados."
} else {
    "Situação normal: nenhum erro relevante."
}

# Monta o relatório consolidado no padrão visual dos scripts do projeto.
$Relatorio = @"
======================================
RELATÓRIO DE MONITORAMENTO DE LOGS
Data: $Data
Computador: $env:COMPUTERNAME
Usuário: $env:USERNAME
Período analisado: Últimas 8 horas
======================================

[1] RESUMO QUANTITATIVO
Eventos Críticos (Nível 1): $TotalCriticos
Eventos de Erro (Nível 2): $TotalErros
Total de ocorrências relevantes: $TotalGeral
Status: $StatusAmbiente

[2] PRINCIPAIS FONTES DE FALHA (TOP 5)
$ResumoFontes

[3] ÚLTIMOS EVENTOS RELEVANTES
$DetalhesRecentes

FIM DO RELATÓRIO

"@

# Acrescenta o relatório ao arquivo de log em UTF-8 e exibe no terminal.
Add-Content -Path $Log -Value $Relatorio -Encoding UTF8
Write-Host $Relatorio
Write-Host "Monitoramento concluído. Consulte: $Log"