# Gera um modelo 3D no Tripo (API v3) e baixa o .glb.
# A chave fica so no computador, na variavel de ambiente TRIPO_API_KEY (nunca no repositorio).
#
# Exemplos:
#   .\tripo.ps1 -Saldo
#   .\tripo.ps1 -Texto "galinha caipira low poly, estilo cozy" -Nome galinha
#   .\tripo.ps1 -Imagem C:\fotos\porco.png -Nome porco
# Saida padrao: D:\Pama days\tripo\<nome>.glb (fora do repositorio; os modelos crus sao grandes).
# Depois, os scripts do Blender (ex.: cavalo\base.py) reduzem e preparam para o Godot.

param(
    [string]$Texto,
    [string]$Imagem,
    [string]$Nome = ('modelo_' + (Get-Date -Format 'yyyyMMdd_HHmmss')),
    [string]$Saida = 'D:\Pama days\tripo',
    [string]$Modelo = 'v3.1-20260211',
    [string]$Base = 'https://openapi.tripo3d.ai/v3',
    [switch]$Saldo
)

$ErrorActionPreference = 'Stop'
$chave = $env:TRIPO_API_KEY
if (-not $chave) { $chave = [Environment]::GetEnvironmentVariable('TRIPO_API_KEY', 'User') }
if (-not $chave) { throw 'Falta a chave: rode  setx TRIPO_API_KEY "sua_chave"  e abra um terminal novo.' }
$cab = @{ Authorization = "Bearer $chave" }

function Chamar($metodo, $caminho, $corpo) {
    $p = @{ Method = $metodo; Uri = "$Base$caminho"; Headers = $cab }
    if ($corpo) {
        $p.Body = [Text.Encoding]::UTF8.GetBytes(($corpo | ConvertTo-Json -Depth 5))
        $p.ContentType = 'application/json; charset=utf-8'
    }
    $r = Invoke-RestMethod @p
    if ($r.code -ne 0) { throw "Tripo respondeu erro: $($r | ConvertTo-Json -Depth 5)" }
    return $r.data
}

if ($Saldo) {
    $s = Chamar 'GET' '/account/balance' $null
    "Saldo: $($s.balance) creditos (congelado: $($s.frozen))"
    return
}
if (-not $Texto -and -not $Imagem) { throw 'Use -Texto "descricao" ou -Imagem caminho.png (ou -Saldo).' }

if ($Imagem) {
    if (-not (Test-Path $Imagem)) { throw "Imagem nao encontrada: $Imagem" }
    'Enviando imagem...'
    $json = & curl.exe -s -H "Authorization: Bearer $chave" -F "file=@$Imagem" "$Base/files"
    $up = $json | ConvertFrom-Json
    if ($up.code -ne 0) { throw "Falha no envio: $json" }
    $tarefa = Chamar 'POST' '/generation/image-to-model' @{ input = $up.data.file_token; model = $Modelo }
} else {
    $tarefa = Chamar 'POST' '/generation/text-to-model' @{ prompt = $Texto; model = $Modelo }
}
$id = $tarefa.task_id
"Tarefa criada: $id"

$fim = (Get-Date).AddMinutes(15)
do {
    Start-Sleep -Seconds 5
    $t = Chamar 'GET' "/tasks/$id" $null
    Write-Host ("  {0} {1}%" -f $t.status, $t.progress)
} while ($t.status -in @('queued', 'running', 'unknown') -and (Get-Date) -lt $fim)

if ($t.status -ne 'success') { throw "Tarefa terminou como '$($t.status)': $($t.error_code) $($t.error_message)" }

$url = $t.output.model_url
if (-not $url) { $url = $t.output.pbr_model }
if (-not $url) { $url = $t.output.model }
if (-not $url) { throw "Nao achei o link do modelo na resposta: $($t.output | ConvertTo-Json -Depth 5)" }

New-Item -ItemType Directory -Force $Saida | Out-Null
$arq = Join-Path $Saida "$Nome.glb"
Invoke-WebRequest -Uri $url -OutFile $arq -UseBasicParsing
if ($t.output.rendered_image_url) {
    Invoke-WebRequest -Uri $t.output.rendered_image_url -OutFile (Join-Path $Saida "$Nome.png") -UseBasicParsing
}
"Pronto: $arq ($([int]((Get-Item $arq).Length / 1KB)) KB, $($t.credits_consumed) creditos)"

