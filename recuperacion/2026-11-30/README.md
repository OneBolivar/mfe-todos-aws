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

## Lo que falta para la página principal

La página https://d1ykub9gcq8bmq.cloudfront.net/ todavía consulta el enlace antiguo del Viewer desde su `registry.json` publicado en AWS de Juan. Hay que actualizar ese archivo en S3 e invalidar `/registry.json` en CloudFront. La actualización de GitHub por sí sola no publica este cambio en AWS; el repositorio no tiene un flujo automático de despliegue para ello.

## Cómo terminar desde CloudShell de Juan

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
