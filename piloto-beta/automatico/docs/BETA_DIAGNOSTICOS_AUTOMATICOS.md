# Diagnósticos automáticos del piloto

En Ajustes → Programa beta, ingresá el código y activá «Enviar diagnósticos automáticamente». Está apagado por defecto. Si lo habilitás, la invitación queda en el almacén seguro del sistema operativo y permite conservar el permiso entre arranques. Tras el primer cuadro de pantalla, un permiso anterior puede generar un aviso de inicio; no se envía nada previo a la primera aceptación. Solo se añaden resultados de descargas normales de navegador iniciadas mientras el permiso está activo (nunca descargas en incógnito ni las del actualizador), sin nombres de archivo, enlaces, historial, registros ni capturas.

Apagar el interruptor cancela el transporte y limpia la cola en memoria (hasta ocho eventos), además de borrar y verificar la credencial. Un marcador no secreto impide restaurar el permiso si la credencial no se pudo borrar; si hay un error, la app lo hace visible y permite reintentar. Si no se puede reintentar, pedir la revocación del código en el servidor. No se retiran reportes ya recibidos. El envío manual sigue disponible.

Se inicia como máximo una solicitud automática por minuto, incluidos los reintentos. Cada evento admite un intento y un reintento con el mismo ID. Sin cola no se crea ningún temporizador ni se hace red. El operador distingue reportes por un alias opaco en una sola pestaña; el dispositivo no conoce ni envía el alias.

Validación nativa pendiente: resolver dependencias, compilar Windows y Android, probar consentimiento tras reiniciar y confirmar borrado/revocación. Reemplazar la versión actual requiere recompilar.

Estado: prototipo no desplegado; no hay conexión a Drive ni autenticación en vivo confirmadas.
