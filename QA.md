# Verificación

## Comprobado
- Build Vite de ambas rutas, JavaScript vanilla sin framework UI.
- Pruebas de validación y CSV con BOM, ñ/tildes, comillas y prevención de fórmulas.
- PostgreSQL real local/PGlite: anonimato sin lectura, RPC atómica, límites, hijo mínimo, honeypot, normalización/orden y ventana de 10 minutos, coordinador único verificado, otras cuentas sin acceso y cascada.
- DOM/jsdom: agregar/quitar hijos, máximo 12, envío deshabilitado, confirmación, error conservando datos, XSS tratado como texto, totales y búsqueda.
- SQL en Supabase real: envío como anon y reintento normalizado crean una familia/un hijo; SELECT anon denegado. Todos los fixtures se revierten con ROLLBACK.
- Migración remota `20261124164753_velada_familias`, proyecto `clbvawvddlybjdzmbpse` separado de NOZZIOLA.
- Asesor de seguridad: solo aviso informativo de RLS sin políticas en tabla privada coordinador. Intencional: ningún cliente tiene acceso; el trigger y funciones privadas autorizadas administran esa fila.

- QR PNG decodificado con ZXing: contiene exactamente https://velada-navidad-copphu.limitlessmyrrh.chatgpt.site/.

## Límites
- No se pudo realizar inspección visual en navegador: este entorno no ofrece la herramienta de navegador requerida para la vista previa administrada. No se presentan capturas inventadas ni se afirma validación visual.
- La creación del usuario Auth con contraseña elegida por el propietario queda como paso del README. La asignación del único rol autorizado ocurre después de confirmar el correo.
- Falta prueba de login real con esa cuenta, carga visual en teléfonos físicos y escaneo impreso del QR.
- Honeypot es protección básica, no protección completa contra abuso automatizado.
- El QR contiene la URL pública final. Sus versiones PNG/SVG no incluyen datos de familias.

## Revisión editorial y boleta — 24 noviembre 2026
- Pruebas de formulario, XSS, CSV, RLS, duplicados y borrado: pasan.
- Build de producción: pasa. Landing sin enlaces admin ni QR: comprobado con DOM.
- WOFF2 oficiales válidos; Tanker y Bespoke Serif contienen 379/381 caracteres Unicode.
- PDF renderizado e inspeccionado: QR no tapa fecha, lugar ni aporte. QR del render decodificado con ZXing a la URL pública correcta.
- No hubo herramienta de navegador disponible para capturas reales; no se afirma verificación visual en navegador ni login real del coordinador aún no creado.

## Actualización de asistencia y clave — 2026-12-05

- `npm test`: validación y CSV, PostgreSQL local con RLS y funciones, duplicados permanentes, escaneo idempotente, DOM del formulario y panel. Una familia pendiente no se incluye en los contadores; la vista Registradas sí la muestra.
- Supabase: respaldo previo fuera del repositorio. Migraciones aplicadas una vez; prueba transaccional de registro, duplicado tras dos días, escaneo y repetición con ROLLBACK. No se dejaron familias ficticias ni llegadas.
- Acceso nativo Auth: clave verificada con respuesta 200 y en navegador. La alternativa Edge fue rechazada por revisión automática y descartada; sus tablas y funciones se retiraron. Ninguna función pública emite sesiones con service-role.
- Chromium real, 1440 px y 390 px: acceso administrativo, cero asistentes con registro pendiente, escáner sin enlaces ni demo, pantalla sin selector demo, confirmación QR móvil con respuesta de registro simulada. Sin errores JavaScript ni desbordamiento horizontal. Red de Supabase encaminada por Node con validación TLS por el certificado proxy del entorno; no se desactivó TLS.
- Capturas de revisión: `/tmp/velada-admin.png`, `/tmp/velada-entrada.png`, `/tmp/velada-pase-mobile.png` (fuera del ZIP).
- Cámara física, impresora y proyector necesitan comprobación en el colegio.
- Avisos existentes de Supabase: tablas privadas sin políticas intencionalmente inaccesibles; protección de contraseñas filtradas desactivada: https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection
- La detección de duplicados usa apellidos + nombres de hijos; no identifica automáticamente errores de escritura. Recuperación desde otro dispositivo requiere coordinación.

## Corrección de asistencia y recuperación

- Causa confirmada: `llegadas.familia_id` es UNIQUE. PostgREST entrega la relación `llegadas` como objeto o null; el panel esperaba un array y fallaba al renderizar familias que sí habían ingresado. Se normalizó la lectura, con pruebas de objeto, null y compatibilidad con array.
- Navegador real: el API devuelve una llegada y el panel muestra una familia y un hijo asistente. Se comprobó la vista Sin ingreso. No se modificaron registros reales.
- Recuperación trasladada al escáner, con búsqueda, verificación de datos, confirmación de reemplazo, estado de ingreso y descarga del QR. Prueba móvil con respuestas simuladas para no invalidar pases reales.
- Cola: prueba automatizada con tres llegadas y temporizadores controlados; 14 segundos por familia, sin interrupción al llegar nuevos eventos, orden y cursor confirmados.
- Capturas: `/tmp/velada-comparison.png`, `/tmp/velada-recovery-mobile.png`.
- No se cambiaron esquemas, permisos, contraseñas ni datos de producción.
