# Envío automático, candidato aislado

Esta carpeta contiene la variante con consentimiento persistente, no un paquete.
Se activa solo mediante consentimiento explícito y una invitación revocable.
Los resultados llegan a la misma hoja, separados por alias del servidor.
No se persisten eventos ni se registran historial, URLs, logs, contraseñas,
correos ni identificadores del equipo. El cliente intenta enviar como máximo
una vez por minuto y solo si existen eventos pendientes.

Se debe integrar en el Alpha sin LAN. El patch es de referencia contra la
base local 0a1fcdd: adaptar los puntos de Ajustes, arranque y resultados de
descarga sin borrar otras correcciones. Ver detalles en
docs/BETA_DIAGNOSTICOS_AUTOMATICOS.md. La dependencia se resolvió localmente;
queda probar Flutter y el almacenamiento seguro real en Windows y Android
antes de publicar un instalador.