# Recuperación del Viewer — 30 de noviembre de 2026

## Lo que ya funciona

El Viewer 1.0.1 quedó publicado en la nueva cuenta de Jesús (677307222383), en Ohio (`us-east-2`).

- Abrir Viewer: https://d29726flhx4l83.cloudfront.net/index.html
- Módulo del Shell: https://d29726flhx4l83.cloudfront.net/todo-viewer.js
- Stack `mfe-todos-viewer`; distribución `E3JLSVTMMNJ0K7`.
- Bucket privado `mfe-todos-viewer-viewerbucket-yvoynyorwht4`.
- Se comprobaron HTTP 200, tipo JavaScript, CORS, caché y hashes de los dos módulos. S3 directo sin credenciales devolvió 403.
- La página independiente mostró las cinco tareas actuales, su detalle y el historial de una tarea. No se crearon, modificaron ni eliminaron tareas.
- Shell, Editor y API compartida siguen disponibles; no hubo que reconstruirlos ni migrar datos.

## Integración principal completada

El 30 de noviembre de 2026 se verificó la sesión de Juan en la cuenta terminada en **8406** y se ejecutó el script preparado. El script confirmó el nuevo módulo y su dependencia por HTTPS con CORS, identificó la distribución oficial del Shell, guardó un respaldo del registro anterior, publicó el enlace nuevo y esperó a que terminara la invalidación de `/registry.json`.

La aplicación https://d1ykub9gcq8bmq.cloudfront.net/ muestra **Editor v1.0.0 y Viewer v1.0.1 activos**. Se comprobaron las cinco tareas existentes, selección del Viewer reflejada en el Editor, detalle e historial. La consola del navegador no registró errores. La API no recibió escrituras de prueba durante esta recuperación.

El registro público respondió HTTP 200 con la nueva URL y `Cache-Control: public,max-age=0,must-revalidate`. No queda pendiente la publicación del registro.

## Procedimiento utilizado en CloudShell de Juan

Los pasos siguientes se conservan para reproducir o revisar la actualización. Ya se completaron en la cuenta de Juan.

1. Entrar en la cuenta AWS que contiene el Shell oficial y abrir CloudShell.
2. Subir `actualizar-shell.sh` de este paquete.
3. Consultar `aws sts get-caller-identity` y comprobar el ID de cuenta.
4. Ejecutar `bash actualizar-shell.sh ID_CUENTA_DEL_SHELL`, sustituyendo el último argumento por ese ID.

El script comprueba la cuenta y busca la distribución con el dominio exacto del Shell. Comprueba que el nuevo Viewer puede descargarse con CORS, identifica el origen S3, guarda un respaldo del registro, conserva las demás entradas y cambia solo la URL del Viewer. Publica con una condición ETag para no pisar una actualización concurrente, e invalida la caché. No crea claves de acceso ni cambia permisos.

5. Abrir el Shell en una sesión nueva. Deben mostrarse los dos paneles activos y `Viewer: v1.0.1`.
6. Seleccionar una tarea existente y comprobar que aparece en el Editor. La comprobación completa de creación/edición/borrado puede hacerse después con una tarea de demostración acordada.

## Descargar el script desde GitHub

Juan puede obtener el script directamente desde el repositorio del equipo:

```bash
curl --fail --silent --show-error --location \
  https://raw.githubusercontent.com/OneBolivar/mfe-todos-aws/main/recuperacion/2026-11-30/actualizar-shell.sh \
  --output actualizar-shell.sh
bash actualizar-shell.sh ID_CUENTA_DEL_SHELL
```

## Evidencia de la recuperación

Se validó el acceso al módulo y a su dependencia con HTTP 200, MIME JavaScript, CORS para el Shell y SHA-256 coincidentes. La compilación del código con la versión 1.0.1 reproduce los dos hashes del artefacto publicado. En navegador se verificaron listado, selección, detalle e historial sobre las tareas existentes. No se realizaron escrituras de datos.

Los respaldos, paquete de publicación y captura quedaron además en la entrega local del proyecto.
