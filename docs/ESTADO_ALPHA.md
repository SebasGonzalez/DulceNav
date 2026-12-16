# DulceNav Alpha: estado y validación

## Qué se ha comprobado

- **Inicio y pestañas:** las pruebas automatizadas cubren búsquedas, apertura y cierre de pestañas y la lógica de retroceso en Android. No sustituyen la prueba del gesto en un teléfono real.
- **Discord:** las pruebas de interfaz verifican que el acceso abre Discord Web cuando se usa y evita duplicar la pestaña. No verifican el inicio de sesión, las llamadas ni la opción de compartir pantalla.
- **Modo Juego:** se verificó que Windows envía y retira el límite de refresco de las vistas web. El modo no altera los FPS del juego.
- **Ajustes y descargas:** las pruebas incluyen estados de error, el diseño de Descargas en una pantalla estrecha y la separación entre perfil y caché.
- **Reportes:** el usuario puede revisar el informe antes de compartirlo. Los registros son opcionales y no se incluyen en la dirección de GitHub.

## Qué falta validar

Las nuevas compilaciones están publicadas como Alpha; las descargas anteriores siguen disponibles. Los paquetes públicos no incluyen el receptor privado de diagnósticos. Faltan una instalación y actualización en Windows limpio, pruebas del visor y los gestos en Android y comprobaciones del filtro de anuncios en sitios reales. Simular varias pestañas no demuestra la capacidad de un servicio para atender a varias personas.

Para publicar comparativas de rendimiento, mediremos CPU y memoria de todos los procesos con las mismas páginas y configuraciones. Los escenarios de navegación sola, Discord Web y Discord Desktop se medirán por separado. Aún no hay cifras comparativas listas para publicidad.

## Integraciones futuras

DulceMind no está activo en la Alpha. DulceCloud tampoco está conectado. La primera integración que se considera permitiría compartir favoritos seleccionados, sin enviar historial, cookies ni credenciales.
