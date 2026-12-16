# Instalador Alpha de DulceNav para Windows

El instalador Alpha se probó en el equipo de desarrollo. La actualización local conservó las preferencias que se comprobaron antes de abrir el navegador. La prueba en un Windows limpio y la firma de distribución todavía están pendientes.

## Qué debe cumplir el paquete

- Mostrar la versión correcta y conservar el identificador de la aplicación en las actualizaciones.
- Guardar los datos y la caché en carpetas separadas del usuario, sin depender de la unidad `D:` ni modificar el perfil de la versión estable.
- Detectar el [entorno de ejecución de WebView2](https://learn.microsoft.com/es-es/microsoft-edge/webview2/concepts/distribution) y explicar qué falta si no está disponible. El instalador no debe pedir que se desactiven las protecciones de Windows.
- Identificar la arquitectura, verificar la firma del instalador y publicar la suma SHA-256 del archivo que se distribuya.

## Antes de compartirlo

Probar la instalación, la apertura, la actualización y la desinstalación en Windows 11 x64 limpio, con una cuenta estándar y sin unidad `D:`. Usar un perfil de prueba para verificar que los marcadores y los ajustes se conservan al actualizar. Repetir con y sin WebView2 y comprobar el mensaje cuando no hay conexión.

En el navegador, probar Inicio, descargas, cierre de pestañas, Modo Juego y apertura de Discord. Registrar el resultado de cada escenario. No distribuir si se detectan fallos de arranque o pérdida de datos.
