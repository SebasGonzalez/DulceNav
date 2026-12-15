# DulceNav · Diagnósticos voluntarios del piloto

## Estado
La hoja de Google Sheets existe con la pestaña DiagnosticsV1. Esta rama no incluye el ID de la hoja, enlaces de invitación, claves, datos de testers, el código privado existente de DulceNav ni instaladores. El repositorio público conserva documentación; el cliente nuevo y su integración se entregan en cliente/. No fusionar ni distribuir un instalador hasta completar los controles de salida.

## Qué ve el tester
En Ajustes → Programa beta pega una invitación una vez por sesión de DulceNav, revisa el resumen y toca Enviar diagnóstico. No escribe un reporte ni inicia sesión en Google. Se transmite la versión de la app, familia del sistema (Windows/Android), rango aproximado de RAM, resultado de apertura del programa beta y un identificador aleatorio para evitar duplicados. El servidor registra la fecha de recepción UTC. No se envían URLs, historial, contraseñas, capturas, logs, nombre de equipo ni actividad en segundo plano. Este primer flujo mide un envío voluntario desde Ajustes: no detecta errores ni mide uso continuo.

## Activación para el propietario
1. Sigue receptor/README.md. Haz el despliegue en tu cuenta de Google Apps Script. La hoja permanece privada y la app web solo acepta escrituras autenticadas con códigos revocables. No compartas la hoja con testers.
2. En la rama de desarrollo Alpha que ya no tiene LAN, ejecuta cliente/Integrar-DulceNavBeta.ps1 con -ProjectRoot y -CheckOnly. Cuando la carpeta esté libre de otros agentes, quita -CheckOnly, revisa el diff y ejecuta las pruebas. cliente/ajustes.patch documenta el enlace para la base local 0a1fcdd.
3. Compila el piloto con --dart-define=DULCENAV_BETA_ENDPOINT=https://script.google.com/macros/s/ID/exec y la versión Alpha habitual. Sin un endpoint válido la pantalla no envía nada. No pongas el código de un tester ni el ID de la hoja en Flutter o en GitHub.
4. Verifica la fila de un envío ficticio y que un reintento no crea otra. Confirma que la hoja no se puede leer sin acceso. Revoca la invitación de prueba. Tras el piloto, borra los registros que ya no se necesiten.

## Instalador: controles de salida
Los dos instaladores Alpha antiguos coinciden con sus SHA-256, pero no están firmados y no contienen estos cambios. El registro local confirma Alpha 1 → Alpha 2 por usuario en el Acer. Genera el paquete desde la rama Alpha correcta, con LAN desactivada, nuevo ícono y la URL aprobada; usa un nombre y número de versión nuevos. Antes de darlo al tester, verifica firma, arranque e instalación por usuario en Windows limpio sin D:, actualización conservando perfil, reporte ficticio y ausencia de pasos que pidan desactivar protecciones. No se ejecutó otro instalador ni se publicó binario.
