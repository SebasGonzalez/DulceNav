# Plan del instalador Alpha de DulceNav para Windows

**Estado:** planificaciÃ³n. No se adjunta ni se publica un instalador nuevo. El punto de partida es el script Inno Setup del proyecto de Windows. La primera plataforma a probar serÃ¡ Windows 11 x64 en un entorno limpio ademÃ¡s del equipo de desarrollo; no anunciar otras plataformas antes de probarlas.

## Antes de empaquetar

1. Construir en modo Release desde una revisiÃ³n identificable de Flutter. Usar la carpeta completa de salida, con su ejecutable, DLL, plugins y assets. Generar el nÃºmero de versiÃ³n y el nombre del instalador desde una sola fuente; no reutilizar el nombre de un instalador previo.
2. Reemplazar la ruta fija del perfil WebView2 por una ruta por usuario, independiente de la letra de disco y de la ubicaciÃ³n del programa. Separar perfil y cachÃ©. No copiar, eliminar ni migrar automÃ¡ticamente un perfil antiguo sin una prueba de preservaciÃ³n.
3. Empaquetar una instalaciÃ³n por usuario sin elevaciÃ³n si la prueba de compatibilidad lo permite. Mantener el identificador del producto para actualizaciones y validar cualquier migraciÃ³n de instalaciones anteriores por separado. El asistente, los errores y la desinstalaciÃ³n deben estar en espaÃ±ol.
4. Detectar el runtime de WebView2. Si falta, ofrecer el instalador oficial Evergreen de Microsoft y una explicaciÃ³n clara si no hay conexiÃ³n. No desactivar SmartScreen, AppLocker ni otras protecciones. [DistribuciÃ³n oficial de WebView2](https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/distribution) Â· [Privilegios en Inno Setup](https://jrsoftware.org/inno-setup/documentation/topic_setup_privilegesrequired.htm)
5. Preparar la firma del ejecutable y del instalador y una suma SHA-256 del archivo final. Publicar archivos solo despuÃ©s de validar el paquete y con autorizaciÃ³n aparte.

## Pruebas antes de compartir

- Usuario estÃ¡ndar, sin checkout y sin unidad D:. InstalaciÃ³n limpia, apertura, salida, reinicio, actualizaciÃ³n desde una instalaciÃ³n anterior y desinstalaciÃ³n sin perder datos de prueba.
- Con y sin WebView2 instalado. Sin conexiÃ³n, mostrar la limitaciÃ³n sin colgarse ni afirmar que el runtime estÃ¡ listo.
- Probar bÃºsqueda desde Inicio, descarga de prueba, cierre de pestaÃ±as, Modo Juego y acceso a Discord sin duplicados. Verificar por separado las funciones que requieran iniciar sesiÃ³n. Sin credenciales reales en entornos de prueba.
- Confirmar firma, versiÃ³n, arquitectura, hash, contenido, tamaÃ±o y permisos del artefacto final. Anotar incidencias y resultados por escenario. Si queda una incidencia que afecta el arranque, los perfiles del navegador o las actualizaciones, no distribuirlo.
