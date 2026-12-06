# Comprobar la entrada y la asistencia

1. Abre `/pantalla/` en la computadora del proyector. Introduce la clave de coordinación y activa Pantalla completa.
2. Abre `/admin/` en otra pestaña. La vista inicial «Asistieron» cuenta solo llegadas reales. «Todas las registradas» muestra el registro completo y «Sin ingreso» filtra a quienes todavía no tienen un escaneo.
3. Una familia completa `/`, descarga su pase QR o toma una captura. Completar el formulario NO aumenta la asistencia.
4. En el teléfono abre `/entrada/`, introduce la misma clave y activa la cámara. Escanea el pase familiar (no el QR de la boleta).
5. El escáner confirma la entrada. El apellido aparece en el auditorio y la familia entra en el panel (actualización cada 5 segundos).
6. Escanear el mismo pase de nuevo no suma ni anuncia dos veces.
7. Para un pase perdido, abre «Recuperar un pase perdido» en `/entrada/`, busca la familia, verifica que le corresponda y pulsa Reemitir pase. El anterior queda invalidado. No se reemite a una familia que ya ingresó.

No hay modo demostración ni pases de prueba en la interfaz. Si haces un ensayo real, cuenta como asistencia: usa una familia ficticia identificable y elimínala desde coordinación al terminar. Las pruebas automatizadas de base de datos usan transacciones revertidas y no dejan registros.

## Qué significan los totales

Familias asistentes: familias con un escaneo confirmado. Hijos de familias asistentes: hijos declarados en esos registros; no implica verificación individual de cada hijo. La lista y el CSV respetan la vista y búsqueda seleccionadas.

## Duplicados y recuperación

El servidor compara apellidos y nombres de hijos, ignorando mayúsculas, espacios repetidos y orden, sin límite de tiempo. No confunde dos familias de iguales apellidos con hijos diferentes. No fusiona registros históricos ni detecta automáticamente cambios de ortografía o listas distintas de hijos.

El pase puede recuperarse al repetir los mismos datos en el navegador que lo generó, gracias a almacenamiento local. Desde otro equipo se avisa del duplicado y coordinación debe reemitirlo. Los apellidos no son una contraseña: escribirlos no permite descargar el pase de otra familia.

## Acceso

Las tres pantallas privadas muestran solo Clave de acceso. Por debajo siguen usando Supabase Auth y RLS con la cuenta coordinadora configurada en `src/login.js`. La clave no está en el código. Cambiarla en Supabase requiere actualizar la clave comunicada al equipo, no el frontend. Una clave compartida concede el mismo acceso a todos los operadores; no hay trazabilidad individual.

## Cola del auditorio
Cada apellido permanece 14 segundos. Las nuevas llegadas esperan en orden y no sustituyen al anuncio activo. El escáner registra inmediatamente la entrada aunque el anuncio esté esperando en la cola.
