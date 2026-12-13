# DulceNav Alpha: estado y criterios de validaciÃ³n

## Comprobado en desarrollo
- El flujo de Inicio usa la pestaÃ±a activa. Se confirmÃ³ la apertura de YouTube desde Inicio en Windows y se aÃ±adieron pruebas de frases y URLs.
- El acceso a Discord se abre bajo demanda y evita duplicar la pestaÃ±a. Las pruebas de interfaz son aisladas: no equivalen a validar una cuenta, voz o pantalla compartida.
- Las mediciones no disponibles no se reemplazan por nÃºmeros de ejemplo. El monitor interno lee la memoria residente del proceso de DulceNav; no incluye por sÃ­ solo todos los procesos de WebView2.
- Modo Juego es manual. Se probÃ³ el envÃ­o del lÃ­mite al puente de WebView2 para vistas abiertas y nuevas y su retirada al apagarlo. No modifica los FPS del juego. Se probaron las reglas de hibernaciÃ³n con pestaÃ±a activa, audio y Discord.
- DulceMind no aparece como funciÃ³n activa ni inicia descargas de modelos. NavegaciÃ³n, bÃºsqueda, modo juego y protecciÃ³n de pestaÃ±as funcionan con reglas locales, sin un modelo de IA.
- En esta ronda hubo 15 pruebas automÃ¡ticas aprobadas y siete advertencias de anÃ¡lisis en el asistente de importaciÃ³n. No se aprobaron todas las pantallas, instalaciones ni combinaciones de hardware.

## Antes de publicar comparaciones
Comparar versiones Release en el mismo equipo, con las mismas pÃ¡ginas, perfil y actividad de Discord. Incluir los procesos hijos de WebView2 y Chrome, medir CPU y memoria privada residente, repetir al menos tres veces y conservar las muestras. Separar navegaciÃ³n sola, navegaciÃ³n con Discord web y navegaciÃ³n con Discord Desktop. Para un juego, controlar la escena y medir tambiÃ©n el tiempo por cuadro. No hay cifras de ahorro comprobadas para publicidad.

## IntegraciÃ³n futura con DulceCloud
La navegaciÃ³n no requiere DulceCloud. El primer flujo previsto es exportar solamente favoritos elegidos por el usuario, sin historial, cookies ni credenciales. En otra fase, un catÃ¡logo firmado podrÃ¡ distribuir actualizaciones compatibles por app, plataforma y canal. La descarga automÃ¡tica serÃ¡ opcional; la instalaciÃ³n seguirÃ¡ requiriendo confirmaciÃ³n. Nada de eso estÃ¡ conectado actualmente.
