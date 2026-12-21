# Día 3 · Servicios, Mockito y PowerMockito

**Objetivo:** escribir la lógica de negocio del tablero y aprender a probarla aislada de la base
de datos con Mockito. Después, enfrentarte a código "legacy" que solo se puede probar con
PowerMockito, y entender por qué.

**Tiempo estimado:** 3–4 horas. Es el día más importante para la entrevista: la oferta nombra
explícitamente *JUnit with Mockito and PowerMockito*.

| Bloque | Requisito de la oferta |
|---|---|
| `@Mock`, `when`, `verify`, `ArgumentCaptor`, `InOrder`, `@Spy`, `@InjectMocks` | Mockito |
| `mockStatic`, `whenNew`, `verifyStatic`, `@PrepareForTest` | PowerMockito |
| JUnit 4 frente a JUnit 5 | JUnit |
| Inyección de dependencias, `Clock` | Core Java / diseño |

```bash
git switch main && git pull
git switch -c dia-3
```

---

## Paso 1 · Piezas pequeñas del servicio (15 min)

En `src/main/java/com/railops/service/`:

📄 `NotificationGateway.java`: avisos a los pasajeros (pantallas, megafonía, app).

```java
package com.railops.service;

public interface NotificationGateway {
    void notifyPassengers(String message);
}
```

📄 `LoggingNotificationGateway.java`: la implementación "de verdad", que de momento solo escribe en el log.

```java
package com.railops.service;

import java.util.logging.Logger;

public class LoggingNotificationGateway implements NotificationGateway {
    private static final Logger LOG = Logger.getLogger(LoggingNotificationGateway.class.getName());

    @Override
    public void notifyPassengers(String message) {
        LOG.info("ANNOUNCEMENT " + message);
    }
}
```

📄 `DepartureNotFoundException.java`: `extends RuntimeException`, con el mensaje
`"Departure " + id + " does not exist"`.

---

## Paso 2 · `DepartureBoardService` (60 min)

📄 `service/DepartureBoardService.java`. Esqueleto:

```java
package com.railops.service;

import com.railops.model.Departure;
import com.railops.model.DepartureStatus;
import com.railops.repository.DepartureRepository;

import java.time.Clock;
import java.time.LocalTime;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.logging.Logger;

public class DepartureBoardService {

    public static final int NOTIFY_THRESHOLD_MINUTES = 10;
    public static final int MAX_DELAY_MINUTES = 720;

    private static final Logger LOG = Logger.getLogger(DepartureBoardService.class.getName());

    private final DepartureRepository repository;
    private final NotificationGateway notifications;
    private final Clock clock;

    public DepartureBoardService(DepartureRepository repository, NotificationGateway notifications, Clock clock) {
        this.repository = Objects.requireNonNull(repository);
        this.notifications = Objects.requireNonNull(notifications);
        this.clock = Objects.requireNonNull(clock);
    }

    public List<Departure> allDepartures() {
        return repository.findAll();
    }

    public Map<String, Double> averageDelayByDestination() {
        return repository.averageDelayByDestination();
    }

    // TODO upcomingDepartures, reportDelay, cancel
}
```

**¿Por qué todo entra por el constructor?** Porque así, en los tests, puedes pasar *mocks*.
Y **¿por qué un `Clock`?** Porque `LocalTime.now()` cambia cada vez que ejecutas el test;
`LocalTime.now(clock)` con un reloj fijo da siempre la misma hora: **tests deterministas**.

Implementa estas reglas:

**`List<Departure> upcomingDepartures(int limit)`**
- `limit <= 0` → `IllegalArgumentException` (sin consultar la base de datos).
- Quita las `DEPARTED` y las que tienen hora real (`expectedTime()`) anterior a ahora (`LocalTime.now(clock)`).
- Ordena por hora real y, si empatan, por número de tren (`Comparator.comparing(...).thenComparing(...)`).
- Devuelve como mucho `limit` (`.limit(limit)`).

**`Departure reportDelay(int departureId, int delayMinutes)`**
1. Retraso < 0 o > `MAX_DELAY_MINUTES` → `IllegalArgumentException`, sin tocar nada más.
2. Carga la salida (`repository.findById`); si no existe → `DepartureNotFoundException`.
3. Si su estado es final (`isFinal()`) → `IllegalStateException` con un mensaje que incluya el estado.
4. `updated = current.withDelay(delayMinutes)` y guárdalo con `repository.update(...)`.
5. Escribe en el log: `LOG.info(() -> "DELAY " + updated.getTrainNumber() + " +" + delayMinutes + "min");`
6. **Solo si** el retraso es ≥ `NOTIFY_THRESHOLD_MINUTES`, avisa a los pasajeros con un mensaje que incluya
   el tren, el destino, los minutos y la nueva hora: `"%s to %s: approx. %d min late, new departure %s"`.
7. Devuelve `updated`.

**`Departure cancel(int departureId)`**
- Igual que los pasos 2 y 3 anteriores; guarda el estado `CANCELLED` (con el mismo retraso);
  `LOG.warning(...)` con `"CANCEL " + tren`; **siempre** avisa con un mensaje que contenga `cancelled`.

Pasos 2 y 3 se repiten: extráelos a métodos privados (`load(id)`, `requireChangeable(d)`).

---

## Paso 3 · Tus primeros tests con Mockito (75 min)

📄 `src/test/java/com/railops/service/DepartureBoardServiceTest.java`

```java
package com.railops.service;

import com.railops.model.Departure;
import com.railops.model.DepartureStatus;
import com.railops.repository.DepartureRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalTime;
import java.time.ZoneOffset;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)        // activa @Mock y comprueba que no sobran "when"
class DepartureBoardServiceTest {

    private static final Clock CLOCK = Clock.fixed(Instant.parse("2026-01-15T08:30:00Z"), ZoneOffset.UTC);

    @Mock private DepartureRepository repository;       // objeto falso: no hay base de datos
    @Mock private NotificationGateway notifications;

    private DepartureBoardService service;

    @BeforeEach
    void setUp() {
        service = new DepartureBoardService(repository, notifications, CLOCK);
    }

    private static Departure dep(int id, String train, String time, int delay, DepartureStatus status) {
        return new Departure(id, train, "München Hbf", 2, LocalTime.parse(time), delay, status);
    }

    @Test
    void smallDelayIsSavedButNotAnnounced() {
        // Arrange: qué devuelve el mock cuando lo llamen
        when(repository.findById(2)).thenReturn(Optional.of(dep(2, "ICE 597", "08:28", 0, DepartureStatus.ON_TIME)));

        // Act
        Departure updated = service.reportDelay(2, 9);

        // Assert: el resultado y las llamadas que se hicieron (o no)
        assertEquals(DepartureStatus.DELAYED, updated.getStatus());
        verify(repository).update(2, 9, DepartureStatus.DELAYED);
        verifyNoInteractions(notifications);
    }
}
```

Fíjate en la estructura **Arrange / Act / Assert**: úsala en todos tus tests.

Ahora escribe tú uno por fila. Cada uno practica una herramienta de Mockito distinta:

| Test | Herramienta nueva |
|---|---|
| Un retraso de 12 min se guarda **y después** se anuncia, y el mensaje contiene `ICE 597` y `08:40` | `InOrder` + `ArgumentCaptor<String>` (con `@Captor`) |
| Retraso 0 sobre un tren `DELAYED` lo deja `ON_TIME` | `verify` con valores exactos |
| Id inexistente → `DepartureNotFoundException` y **nunca** se llama a `update` | `verify(repository, never()).update(anyInt(), anyInt(), any())` |
| Tren cancelado → `IllegalStateException` cuyo mensaje contiene `CANCELLED`, sin guardar ni avisar | `assertThrows` devuelve la excepción |
| Retraso -5 o 721 → `IllegalArgumentException` y no se toca nada | `verifyNoInteractions(repository, notifications)` |
| `upcomingDepartures`: con un `DEPARTED`, uno de las 08:20 (ya pasado), uno de las 08:28 con +12 y otro de las 08:34, devuelve `ICE 1511` y luego `ICE 597` | `when(repository.findAll()).thenReturn(List.of(...))` |
| `upcomingDepartures(0)` lanza excepción sin consultar nada | `verifyNoInteractions` |
| `cancel` guarda `CANCELLED` y avisa con un texto que contiene `cancelled` | `ArgumentMatchers.contains("cancelled")` |

Para el `InOrder`:

```java
InOrder order = inOrder(repository, notifications);
order.verify(repository).update(2, 12, DepartureStatus.DELAYED);
order.verify(notifications).notifyPassengers(message.capture());
assertTrue(message.getValue().contains("08:40"));
```

**Experimento:** añade en un test un `when(repository.findAll()).thenReturn(List.of());` que no
se use y ejecútalo. Verás `UnnecessaryStubbingException`: la extensión de Mockito es estricta
para que los tests no acumulen configuración inútil. Quítalo.

**Opcional:** agrupa los tests con clases internas `@Nested class ReportDelay { ... }`. Se ve
mejor en el informe.

---

## Paso 4 · `@Spy` e `@InjectMocks` (20 min)

📄 `src/test/java/com/railops/service/TrackConflictServiceTest.java`

```java
@ExtendWith(MockitoExtension.class)
class TrackConflictServiceTest {

    @Mock private TrackRepository repository;        // falso
    @Spy private ConflictDetector detector;          // REAL, pero Mockito registra las llamadas
    @InjectMocks private TrackConflictService service;  // Mockito lo construye pasándole los dos de arriba

    @Test
    void loadsOccupationsAndDelegatesToTheRealDetector() {
        // TODO: el repositorio devuelve 2 ocupaciones solapadas en T3,
        //       findConflicts() devuelve 1 conflicto,
        //       y verify(detector).detect(esaLista)
    }
}
```

**Mock vs spy:** un mock no ejecuta nada real (devuelve `null`, `0`, listas vacías...). Un spy
ejecuta el código real y además permite verificar o sobrescribir llamadas concretas.

---

## Paso 5 · Mockear JDBC (30 min)

¿Cómo compruebas que el repositorio **cierra la conexión** o que pasa los parámetros en el orden
correcto? Con una base de datos real no se ve. Con mocks, sí.

📄 `src/test/java/com/railops/repository/JdbcDepartureRepositoryMockTest.java`

```java
@ExtendWith(MockitoExtension.class)
class JdbcDepartureRepositoryMockTest {

    @Mock private ConnectionProvider connections;
    @Mock private Connection connection;            // java.sql.Connection
    @Mock private PreparedStatement statement;
    @InjectMocks private JdbcDepartureRepository repository;

    @Test
    void updateBindsParametersInOrderAndClosesResources() throws SQLException {
        when(connections.getConnection()).thenReturn(connection);
        when(connection.prepareStatement(JdbcDepartureRepository.UPDATE)).thenReturn(statement);
        when(statement.executeUpdate()).thenReturn(1);

        assertTrue(repository.update(42, 7, DepartureStatus.DELAYED));

        verify(statement).setInt(1, 7);
        verify(statement).setString(2, "DELAYED");
        verify(statement).setInt(3, 42);
        verify(statement).close();
        verify(connection).close();
    }
}
```

Añade tú:
1. Si `getConnection()` lanza `SQLException` (`thenThrow`), el repositorio lanza
   `DataAccessException` y `getCause()` es **la misma** excepción (`assertSame`).
2. Si `prepareStatement` falla, la conexión se cierra igualmente.

Ya ves por qué el día 2 creaste `ConnectionProvider`: sin esa interfaz este test no sería posible.

---

## Paso 6 · Código legacy (30 min)

En muchas empresas hay código antiguo que no se puede cambiar de golpe: llamadas a métodos
`static` de librerías de terceros, objetos creados con `new` dentro de los métodos... Vamos a
simularlo. Todo en `src/main/java/com/railops/legacy/`.

📄 `LegacySignalSystem.java`: la "API del fabricante" del enclavamiento (el sistema que
controla señales y agujas). Clase `final` y métodos `static`.

```java
package com.railops.legacy;

public final class LegacySignalSystem {

    public static final String SIMULATOR_PROPERTY = "railops.simulator";

    private LegacySignalSystem() {
    }

    public static boolean isPlatformFree(int platform) {
        requireConnection();
        return platform % 7 != 0;      // simulador: las vías 7 y 14 están en obras
    }

    public static String firmwareVersion() {
        requireConnection();
        return "SIM-4.2.1";
    }

    private static void requireConnection() {
        if (!Boolean.getBoolean(SIMULATOR_PROPERTY)) {
            throw new IllegalStateException("No connection to interlocking hardware");
        }
    }
}
```

📄 `AuditLogWriter.java`: escribe en `logs/audit.log`; su **constructor** crea carpetas en
disco. Cópiala de la solución.

📄 `PlatformOccupiedException.java`: mensaje `"Platform " + platform + " is not free according to the interlocking"`.

📄 `PlatformChangeService.java`. Escríbelo tú con estas reglas:
1. Estado final → `IllegalStateException`.
2. Misma vía que la actual → devuelve la misma salida sin hacer nada más.
3. `if (!LegacySignalSystem.isPlatformFree(newPlatform))` → `PlatformOccupiedException`.
4. `AuditLogWriter audit = new AuditLogWriter();` y
   `audit.write(String.format("PLATFORM_CHANGE %s %d->%d", tren, vía_antigua, vía_nueva));`
5. Devuelve `departure.withPlatform(newPlatform)`.

**Experimento importante:** escribe un test normal de JUnit 5 que llame a `changePlatform(..., 5)`.
Falla con `No connection to interlocking hardware`. Con Mockito normal (versión 3, sin *inline
mock maker*) **no puedes** simular un método `static` ni el `new AuditLogWriter()` que está
dentro del método. Borra ese test.

---

## Paso 7 · PowerMockito (45 min)

PowerMock carga las clases con su propio *classloader* y les reescribe el bytecode, así que
puede simular métodos `static`, clases `final`, métodos privados y constructores. No funciona
con JUnit 5, así que los tests se escriben con **JUnit 4**; Maven lo ejecuta junto a los de JUnit 5 gracias al `junit-vintage-engine`.

📄 `src/test/java/com/railops/legacy/PlatformChangeServiceTest.java`

```java
package com.railops.legacy;

import com.railops.model.Departure;
import com.railops.model.DepartureStatus;
import org.junit.Before;                       // ¡JUnit 4! (no org.junit.jupiter)
import org.junit.Test;
import org.junit.runner.RunWith;
import org.mockito.Mock;
import org.powermock.api.mockito.PowerMockito;
import org.powermock.core.classloader.annotations.PowerMockIgnore;
import org.powermock.core.classloader.annotations.PrepareForTest;
import org.powermock.modules.junit4.PowerMockRunner;

import java.time.LocalTime;

import static org.junit.Assert.assertEquals;
import static org.mockito.Mockito.verify;

@RunWith(PowerMockRunner.class)
// La clase con los static Y la clase que hace el "new":
@PrepareForTest({PlatformChangeService.class, LegacySignalSystem.class})
// Clases del JDK que PowerMock no debe tocar (necesario en Java 17):
@PowerMockIgnore({"javax.management.*", "jdk.internal.reflect.*", "javax.xml.*", "org.xml.*", "org.w3c.*",
        "com.sun.org.apache.xerces.*"})
public class PlatformChangeServiceTest {          // en JUnit 4 la clase y los tests son public

    @Mock private AuditLogWriter audit;

    private final PlatformChangeService service = new PlatformChangeService();
    private final Departure ice597 =
            new Departure(2, "ICE 597", "München Hbf", 2, LocalTime.of(8, 28), 0, DepartureStatus.ON_TIME);

    @Before
    public void setUp() throws Exception {
        PowerMockito.mockStatic(LegacySignalSystem.class);
        PowerMockito.whenNew(AuditLogWriter.class).withNoArguments().thenReturn(audit);
    }

    @Test
    public void movesTrainWhenInterlockingReportsPlatformFree() throws Exception {
        PowerMockito.when(LegacySignalSystem.isPlatformFree(5)).thenReturn(true);

        Departure moved = service.changePlatform(ice597, 5);

        assertEquals(5, moved.getPlatform());

        PowerMockito.verifyStatic(LegacySignalSystem.class);   // "la siguiente llamada static..."
        LegacySignalSystem.isPlatformFree(5);                  // "...debe haber ocurrido así"

        PowerMockito.verifyNew(AuditLogWriter.class).withNoArguments();
        verify(audit).write("PLATFORM_CHANGE ICE 597 2->5");
    }
}
```

La sintaxis de `verifyStatic` es rara: se llama primero a `verifyStatic(...)` y luego al método
`static` que quieres comprobar. Es una de las preguntas típicas.

Escribe tú:

1. **Vía ocupada:** `isPlatformFree(7)` devuelve `false` → `PlatformOccupiedException` con el
   mensaje exacto, y `PowerMockito.verifyNew(AuditLogWriter.class, never()).withNoArguments()`.
   Prueba la excepción con `try { ...; fail(...); } catch (...)`, que es el estilo de JUnit 4.
2. **Misma vía:** devuelve el mismo objeto (`assertSame`) y no se consulta el enclavamiento:
   `PowerMockito.verifyStatic(LegacySignalSystem.class, never());` y en la línea siguiente
   `LegacySignalSystem.isPlatformFree(anyInt());`
3. **Tren cancelado:** `@Test(expected = IllegalStateException.class)`. Así se escribía antes de `assertThrows`.

```bash
bash scripts/run-tests.sh PlatformChangeServiceTest
bash scripts/run-tests.sh          # todo junto: JUnit 5 y JUnit 4 en el mismo informe
```

**Si falla con `InaccessibleObjectException` o algo de `java.lang.reflect`:** son los módulos de
Java 17. Mira los `--add-opens` del `pom.xml`; si ejecutas desde el panel de tests de VS Code,
están también en `.devcontainer/devcontainer.json`.

**Reflexión (para la entrevista):** PowerMock funciona, pero es lento, no va con JUnit 5 ni con
Mockito 4/5, y no publica versiones nuevas desde 2020. La solución de fondo es rediseñar:
inyectar interfaces en lugar de llamar a `static` y hacer `new`. Si te queda tiempo, haz el
ejercicio **3.2** de `docs/ejercicios.md` y compara los dos tests.

---

## Cierre del día

```bash
bash scripts/run-tests.sh
git add . && git commit -m "Day 3: services with Mockito, legacy code with PowerMockito"
git push -u origin dia-3
```

Pull Request, CI en verde y fusiona.

### Preguntas de repaso (en inglés)

1. Mock vs spy vs stub: what's the difference?
2. When do you need `doReturn(...).when(...)` instead of `when(...).thenReturn(...)`?
3. How do you verify that a method was **not** called? And the order of two calls?
4. What can PowerMockito do that classic Mockito can't? Why do you need `@PrepareForTest` on the class that calls `new`?
5. Name three drawbacks of PowerMock and how you'd make the legacy code testable without it.
6. Why inject a `Clock` instead of calling `LocalTime.now()`?
7. Three differences between JUnit 4 and JUnit 5.

➡️ Mañana: [Día 4 · JavaFX, la aplicación y CI](dia-4.md)
