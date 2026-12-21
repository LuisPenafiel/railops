# Ejercicios de práctica

Cada bloque corresponde a un requisito de la oferta. Haz los ejercicios en una rama nueva
(`git switch -c ejercicio-1`) y abre un Pull Request contra `main`: el CI de GitHub Actions
ejecutará todos los tests y te dirá si algo se ha roto, como en un equipo real.

Regla de oro: **escribe el test primero** (rojo), luego el código (verde), luego limpia (refactor).

---

## 1. Core Java

**1.1 Filtrar por destino.** Añade `DepartureBoardService.departuresTo(String destination)`
que devuelva las salidas a ese destino sin distinguir mayúsculas/minúsculas, ordenadas por hora
real. Usa streams. Escribe antes el test en `DepartureBoardServiceTest`.

**1.2 Distancia mínima entre trenes (headway).** En la vida real no basta con que dos trenes no
coincidan en la vía: entre uno y el siguiente tiene que haber una separación mínima.
Añade a `ConflictDetector` un método `detect(List<TrackOccupation>, Duration minHeadway)` que
también marque como conflicto dos ocupaciones separadas por menos de `minHeadway`.
Piensa en los casos límite: separación exactamente igual al mínimo, vías distintas, lista vacía.

**1.3 Persistir el cambio de vía.** Ahora mismo el cambio de vía solo vive en memoria.
Añade `boolean updatePlatform(int id, int platform)` a `DepartureRepository` y a
`JdbcDepartureRepository` y úsalo desde la UI.

**1.4 Equals y hashCode.** Explica (en voz alta, en inglés) por qué `Departure` sobrescribe ambos
y qué pasaría en un `HashSet<Departure>` si solo sobrescribiera `equals`.

## 2. JUnit + Mockito

**2.1** Test: `cancel()` sobre una salida `DEPARTED` lanza `IllegalStateException`, no guarda nada
y no avisa a nadie (`verifyNoInteractions`, `verify(..., never())`).

**2.2** Con un `ArgumentCaptor`, comprueba el texto exacto del aviso de cancelación.

**2.3** Haz que `NotificationGateway.notifyPassengers` lance una excepción con
`doThrow(...).when(notifications).notifyPassengers(anyString())`. Decide qué debería pasar
(¿se guarda el retraso igualmente?) y escribe el test que lo garantice.

**2.4** Test parametrizado (`@ParameterizedTest` + `@CsvSource`) para `ConflictDetector`
con al menos 6 combinaciones de intervalos.

## 3. PowerMockito (código legacy)

**3.1** Añade `String diagnostics()` a `PlatformChangeService` que devuelva
`"Interlocking firmware " + LegacySignalSystem.firmwareVersion()`. Pruébalo con
`PowerMockito.mockStatic` en `PlatformChangeServiceTest`.

**3.2 El ejercicio importante: eliminar la necesidad de PowerMock.**
1. Crea las interfaces `SignalPort` (`boolean isPlatformFree(int)`) y `AuditPort` (`void write(String)`).
2. Crea adaptadores que llamen a `LegacySignalSystem` y `AuditLogWriter`.
3. Inyecta los puertos por constructor en `PlatformChangeService`.
4. Reescribe el test con JUnit 5 + Mockito normal y compara velocidad y legibilidad.

Esto es exactamente lo que se espera que sepas contar en una entrevista: *"PowerMock lets me
test legacy code I can't change yet; the long-term fix is dependency injection."*

## 4. JavaFX

**4.1** Añade un `ComboBox<String>` encima de la tabla para filtrar por destino
(pista: `FilteredList` sobre la `ObservableList`).

**4.2** Refresco automático cada 30 s con un `Timeline`. ¿En qué hilo se ejecuta? ¿Y la consulta SQL?

**4.3** Pide confirmación antes de cancelar un tren (`Alert.AlertType.CONFIRMATION`).

**4.4** Colorea la columna *Vía* en amarillo cuando la vía ha cambiado respecto a la planificada
(necesitas guardar la vía original).

## 5. SQL

Ejecuta las consultas con `bash scripts/db-shell.sh` (antes, una vez, `bash scripts/init-db.sh`
para crear la base). Las de ejemplo están en `sql/practica.sql`.

**5.1** ¿Cuántas salidas tiene cada vía (`platform`)? Solo las vías con 2 o más.

**5.2** El tren con más retraso de cada categoría (pista: ventana `RANK()` o subconsulta correlacionada).

**5.3** Crea una tabla `incidents (id, departure_id FK, reported_at TIMESTAMP, description)`,
inserta 3 filas y lista las salidas con su número de incidencias, incluidas las que tienen 0
(`LEFT JOIN` + `COUNT(i.id)`).

**5.4** Crea una vista `v_board` con el JOIN del tablero y úsala desde `JdbcDepartureRepository`.

**5.5** Explica por qué `JdbcDepartureRepository` usa `PreparedStatement` con `?` y no
concatenación de cadenas (SQL injection).

## 6. Linux

Trabaja en el terminal del Codespace. Referencia rápida en `docs/linux.md`.

**6.1** Con `grep -rn`, encuentra todas las clases que usan `LegacySignalSystem`.

**6.2** Cuenta las líneas de código Java de `src/main` y de `src/test` por separado
(`find ... -name '*.java' | xargs wc -l`).

**6.3** Arranca la app, registra retrasos desde la UI y sigue el log en vivo en otro terminal
con `tail -f logs/railops.log | grep --line-buffered DELAY`.

**6.4** Encuentra el proceso Java de la app (`ps aux | grep -i railops` o `pgrep -af java`) y
termínalo con `kill <PID>`. ¿Qué diferencia hay con `kill -9`?

**6.5** Amplía `scripts/analyze-logs.sh` para mostrar los 3 minutos del día con más avisos
(`ANNOUNCEMENT`).
