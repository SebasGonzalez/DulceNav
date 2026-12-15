[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$ProjectRoot,[switch]$CheckOnly)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath $ProjectRoot).Path
$manifest=Get-Content -LiteralPath (Join-Path $root 'pubspec.yaml') -Raw
if($manifest -notmatch '(?m)^name:\s*dulcenav\s*$'){throw 'No es un proyecto DulceNav.'}
$utf8=[Text.UTF8Encoding]::new($false)
$settings=Join-Path $root 'lib/ui/screens/settings_screen.dart'
$original=[IO.File]::ReadAllText($settings,$utf8)
$nl=if($original.Contains([Environment]::NewLine)){[Environment]::NewLine}else{[string][char]10}
$import="import 'error_report_screen.dart';"
if(([regex]::Matches($original,[regex]::Escape($import))).Count -ne 1 -or $original.Contains('BetaDiagnosticsScreen')){throw 'Revisar importación de Ajustes antes de integrar.'}
$appbars=[regex]::Matches($original,'(?m)^      appBar: AppBar\((?=\r?$)')
if($appbars.Count -ne 1){throw 'No se encontró un encabezado único de Ajustes.'}
$match=$appbars[0]
$next=$original.Substring($match.Index)
$cut=$next.IndexOf('      body:',[StringComparison]::Ordinal)
if($cut -le 0 -or $next.Substring(0,$cut) -match '(?m)^\s*actions\s*:'){throw 'El encabezado ya tiene acciones o su estructura cambió; integrar manualmente.'}
$button=@'
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const BetaDiagnosticsScreen(),
              ),
            ),
            child: const Text('Programa beta'),
          ),
        ],
'@
$s=$original.Insert($match.Index+$match.Length,$nl+($button.TrimEnd() -replace '\r?\n',$nl))
$s=$s.Replace($import,$import+$nl+"import 'beta_diagnostics_screen.dart';")
$files=@('lib/core/services/beta_diagnostics_service.dart','lib/ui/screens/beta_diagnostics_screen.dart','test/beta_diagnostics_test.dart')
foreach($file in $files){
  if(-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $file) -PathType Leaf)){throw "Archivo de origen no disponible: $file"}
  $target=Join-Path $root $file
  if(Test-Path -LiteralPath $target){throw "No se sobrescribe: $target"}
  if(-not (Test-Path -LiteralPath (Split-Path $target) -PathType Container)){throw "Directorio de destino no disponible: $target"}
}
if($CheckOnly){Write-Output 'Integración posible; no se cambiaron archivos.';return}
if($PSCmdlet.ShouldProcess($root,'Integrar pantalla y cliente del piloto beta')){
  if([IO.File]::ReadAllText($settings,$utf8) -cne $original){throw 'Ajustes cambió mientras se verificaba. Reintentar cuando esté libre.'}
  foreach($file in $files){[IO.File]::Copy((Join-Path $PSScriptRoot $file),(Join-Path $root $file),$false)}
  [IO.File]::WriteAllText($settings,$s,$utf8)
  Write-Output 'Integración aplicada. Ejecuta las pruebas antes de compilar.'
}
