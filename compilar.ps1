param(
    [string]$Archivo = "main.tex"
)

$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    if (-not (Get-Command lualatex -ErrorAction SilentlyContinue)) {
        throw 'No se encontró LuaLaTeX. Instala TeX Live o MiKTeX, o sube el proyecto a Overleaf seleccionando LuaLaTeX.'
    }
    & lualatex -interaction=nonstopmode -halt-on-error -file-line-error $Archivo
    if ($LASTEXITCODE -ne 0) { throw "La compilación falló. Revisa el archivo .log." }
    $pdf = [System.IO.Path]::ChangeExtension($Archivo, ".pdf")
    Write-Host "PDF listo: $pdf"
} finally {
    Pop-Location
}
