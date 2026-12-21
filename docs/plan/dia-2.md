# Día 2 · SQL, JDBC y algo de Linux

**Objetivo:** entender la base de datos, practicar SQL desde el terminal y escribir la capa
que la lee y la escribe desde Java con JDBC, probada contra una base de datos real en memoria.

**Tiempo estimado:** 3–4 horas.
**Al terminar tendrás:** la base de datos creada, 9 consultas SQL practicadas, los repositorios
JDBC y tests de integración en verde.

| Bloque | Requisito de la oferta |
|---|---|
| Tablas, claves, JOIN, GROUP BY | Basic knowledge on SQL |
| `PreparedStatement`, `ResultSet`, transacciones | SQL desde Java |
| Terminal, scripts, `grep`/`find`/`wc` | Knowledge on Linux commands |
| Tests de integración con H2 | JUnit |

```bash
git switch main && git pull
git switch -c dia-2
```

---

## Paso 1 · Leer el esquema (30 min)

Abre `src/main/resources/db/schema.sql`. Hay 4 tablas:

```
stations (id, code, name)
   ▲  ▲
   │  └───────────────────────────┐
departures (id, train_number ──► trains, origin_station_id, destination_station_id,
            platform, scheduled_time, delay_minutes, status)

trains (train_number, category, operator_name)
   ▲
track_occupations (id, track_id, train_number, occupied_from, occupied_to)
```

Localiza en el fichero un ejemplo de cada cosa y apunta para qué sirve:

| Elemento | Para qué sirve |
|---|---|
| `PRIMARY KEY` | identifica cada fila; no se repite ni es nulo |
| `REFERENCES` (foreign key) | no puedes insertar una salida de un tren que no existe |
| `CHECK` | regla que la base de datos garantiza aunque el código Java falle |
| `DEFAULT` | valor si no se indica en el `INSERT` |
| `AUTO_INCREMENT` | la base de datos genera el `id` |
| `CREATE INDEX` | acelera búsquedas y ordenaciones por esas columnas |

Abre `data.sql` y, **sin ejecutar nada**, busca qué dos pares de trenes van a coincidir en la
misma vía a la vez. Mañana el código lo confirmará.

---

## Paso 2 · Crear la base de datos desde el terminal (20 min)

```bash
bash scripts/init-db.sh
```

Debe terminar mostrando `9` estaciones y `12` salidas. Abre el script (`cat scripts/init-db.sh`) y
entiende cada línea:

- `set -euo pipefail`: el script se para en el primer error, si una variable no existe o si falla un comando dentro de una tubería.
- `cd "$(dirname "$0")/.."`: va a la raíz del proyecto, lo ejecutes desde donde lo ejecutes.
- `$(bash scripts/h2-jar.sh)`: guarda en una variable la salida de otro comando.
- El bucle `for ... do ... done` ejecuta los dos ficheros SQL.

Comprueba el resultado con comandos de Linux:

```bash
ls -lh data/                     # el fichero de la base de datos y su tamaño
du -sh ~/.m2                     # cuánto ocupan las dependencias de Maven
```

---

## Paso 3 · Practicar SQL (60 min)

Abre la consola interactiva:

```bash
bash scripts/db-shell.sh
```

Prueba primero lo básico (escribe `exit` para salir):

```sql
SHOW TABLES;
SELECT * FROM trains;
SELECT * FROM departures WHERE platform = 11;
```

Ahora abre `sql/practica.sql` y ejecuta las consultas **una a una** copiándolas en la consola.
Antes de ejecutar cada una, intenta predecir el resultado. Las más importantes para la entrevista:

| Nº | Qué practica |
|---|---|
| 2 | `INNER JOIN` |
| 3 | `GROUP BY` con `COUNT`, `AVG`, `MAX` y `CASE` |
| 4 | `HAVING` (filtrar grupos) frente a `WHERE` (filtrar filas) |
| 5 | `LEFT JOIN ... WHERE ... IS NULL` (filas sin pareja) |
| 7 | *self-join*: los conflictos de vía calculados en SQL |

Después, sin mirar soluciones, resuelve los ejercicios **5.1** y **5.2** de `docs/ejercicios.md`.

Para terminar, prueba una transacción línea a línea (`sql/transacciones.sql`): cambia un retraso,
compruébalo, haz `ROLLBACK` y verás que vuelve al valor original.

**Si rompes los datos:** `bash scripts/init-db.sh` los deja como al principio.

---

## Paso 4 · La base de la capa de datos (30 min)

Todo hoy va en `src/main/java/com/railops/repository/`.

📄 `DataAccessException.java`

```java
package com.railops.repository;

/** Unchecked wrapper so callers are not forced to handle SQLException everywhere. */
public class DataAccessException extends RuntimeException {
    public DataAccessException(String message, Throwable cause) {
        super(message, cause);
    }
}
```

**Concepto:** `SQLException` es *checked* (obliga a usar `try`/`catch` o `throws`). La
envolvemos en una *unchecked* **guardando la causa** (`cause`), para que el resto del código no
dependa de JDBC y no se pierda el error original.

📄 `ConnectionProvider.java`

```java
package com.railops.repository;

import java.sql.Connection;
import java.sql.SQLException;

@FunctionalInterface
public interface ConnectionProvider {
    Connection getConnection() throws SQLException;
}
```

**Por qué una interfaz tan pequeña:** el día 3 la sustituirás por un *mock* de Mockito para
probar el repositorio sin base de datos.

📄 `Database.java`: crea conexiones H2 y carga `schema.sql` + `data.sql` la primera vez.
Cópiala de la solución (`railops.zip`, misma ruta): leer ficheros de recursos es código
repetitivo. Lo importante es que entiendas:

- `FILE_URL = "jdbc:h2:./data/railops;AUTO_SERVER=TRUE"`: la misma base que acabas de crear.
  `AUTO_SERVER` permite abrir la consola SQL mientras la app está en marcha.
- `inMemory(name)`: una base **en memoria**, nueva y aislada, para cada test.
- `initialize()`: ejecuta el esquema y, **solo si no hay datos**, inserta los de ejemplo.

---

## Paso 5 · `JdbcDepartureRepository` (75 min)

📄 `DepartureRepository.java`: el contrato.

```java
package com.railops.repository;

import com.railops.model.Departure;
import com.railops.model.DepartureStatus;

import java.util.List;
import java.util.Map;
import java.util.Optional;

public interface DepartureRepository {

    List<Departure> findAll();

    Optional<Departure> findById(int id);

    /** @return true if a row was updated */
    boolean update(int id, int delayMinutes, DepartureStatus status);

    /** Average delay in minutes per destination name, ignoring cancelled trains. */
    Map<String, Double> averageDelayByDestination();
}
```

📄 `JdbcDepartureRepository.java`. Te doy `findAll` y el mapeo de filas completos; tú escribes el resto.

```java
package com.railops.repository;

import com.railops.model.Departure;
import com.railops.model.DepartureStatus;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

public class JdbcDepartureRepository implements DepartureRepository {

    static final String SELECT_BASE = """
            SELECT d.id, d.train_number, s.name AS destination, d.platform,
                   d.scheduled_time, d.delay_minutes, d.status
            FROM departures d
            JOIN stations s ON s.id = d.destination_station_id
            """;

    static final String FIND_ALL = SELECT_BASE + " ORDER BY d.scheduled_time";
    static final String FIND_BY_ID = SELECT_BASE + " WHERE d.id = ?";
    static final String UPDATE = "UPDATE departures SET delay_minutes = ?, status = ? WHERE id = ?";
    static final String AVG_DELAY_BY_DESTINATION = """
            -- TODO: media de delay_minutes por nombre de destino,
            --       sin los CANCELLED, de mayor a menor (y por nombre si empatan).
            --       Pista: es casi la consulta 3 de sql/practica.sql
            """;

    private final ConnectionProvider connections;

    public JdbcDepartureRepository(ConnectionProvider connections) {
        this.connections = connections;
    }

    @Override
    public List<Departure> findAll() {
        try (Connection c = connections.getConnection();
             PreparedStatement ps = c.prepareStatement(FIND_ALL);
             ResultSet rs = ps.executeQuery()) {
            List<Departure> result = new ArrayList<>();
            while (rs.next()) {
                result.add(map(rs));
            }
            return result;
        } catch (SQLException e) {
            throw new DataAccessException("findAll failed", e);
        }
    }

    // TODO findById: como findAll, pero
    //   1) ps.setInt(1, id) ANTES de ejecutar
    //   2) el ResultSet en un segundo try-with-resources
    //   3) devuelve Optional.of(map(rs)) si hay fila, Optional.empty() si no
    //   mensaje del error: "findById(" + id + ") failed"

    // TODO update: setInt / setString (status.name()) / setInt en el orden de los "?"
    //   y devuelve ps.executeUpdate() == 1

    // TODO averageDelayByDestination: recorre el ResultSet y rellena un LinkedHashMap
    //   (LinkedHashMap conserva el orden del ORDER BY; HashMap no)

    private static Departure map(ResultSet rs) throws SQLException {
        return new Departure(
                rs.getInt("id"),
                rs.getString("train_number"),
                rs.getString("destination"),
                rs.getInt("platform"),
                rs.getTime("scheduled_time").toLocalTime(),
                rs.getInt("delay_minutes"),
                DepartureStatus.valueOf(rs.getString("status")));
    }
}
```

> Prueba primero tu consulta de `AVG_DELAY_BY_DESTINATION` en `db-shell.sh`; cuando devuelva lo
> que esperas, pégala en Java. Es lo que se hace en el trabajo real.

**Conceptos clave:**
- **`try`-with-resources** cierra `ResultSet`, `PreparedStatement` y `Connection`, en orden
  inverso, aunque haya una excepción. Olvidar cerrar conexiones es un fallo clásico en producción.
- **`PreparedStatement` con `?`** en lugar de concatenar texto: evita la **SQL injection**
  (`"... WHERE id = " + userInput` permitiría ejecutar SQL arbitrario) y la base de datos puede
  reutilizar el plan de ejecución.
- Los parámetros empiezan en **1**, no en 0.

---

## Paso 6 · Tests de integración con H2 en memoria (45 min)

Los tests con *mocks* (mañana) comprueban tu Java. Estos comprueban que **el SQL es correcto**.

📄 `src/test/java/com/railops/repository/JdbcDepartureRepositoryTest.java`

```java
package com.railops.repository;

import com.railops.model.Departure;
import com.railops.model.DepartureStatus;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;

class JdbcDepartureRepositoryTest {

    private JdbcDepartureRepository repository;

    @BeforeEach
    void setUp() {
        // UUID: cada test tiene su propia base de datos, así no se pisan entre ellos
        Database db = Database.inMemory("test-" + UUID.randomUUID()).initialize();
        repository = new JdbcDepartureRepository(db);
    }

    @Test
    void findAllReturnsTheTwelveSampleDepartures() {
        List<Departure> all = repository.findAll();
        assertEquals(12, all.size());
    }

    @Test
    void findByIdJoinsTheDestinationName() {
        Departure ice597 = repository.findById(2).orElseThrow();
        assertEquals("München Hbf", ice597.getDestination());
        assertEquals(DepartureStatus.DELAYED, ice597.getStatus());
    }
}
```

Añade tú:

1. `findAll` viene ordenado por hora (recorre la lista y compara cada elemento con el anterior).
2. `findById(999)` está vacío.
3. `update(3, 15, DELAYED)` devuelve `true` y, al volver a leer, el retraso es 15.
4. `update(999, ...)` devuelve `false`.
5. `averageDelayByDestination()`: el primero es `Rostock Hbf` con 25.0, `München Hbf` = 6.0 y
   `Dresden Hbf` = 8.0. **Calcula a mano** por qué Dresden da 8 y no 4 (mira `data.sql`).

```bash
bash scripts/run-tests.sh JdbcDepartureRepositoryTest
```

---

## Paso 7 · Las vías y el primer servicio (30 min)

📄 `repository/TrackRepository.java`: una interfaz con `List<TrackOccupation> findAllOccupations();`

📄 `repository/JdbcTrackRepository.java`: escríbelo tú siguiendo el patrón de `findAll`.
Consulta: `SELECT track_id, train_number, occupied_from, occupied_to FROM track_occupations ORDER BY track_id, occupied_from`.

📄 `service/TrackConflictService.java`: une el repositorio con el detector del día 1.

```java
package com.railops.service;

import com.railops.model.Conflict;
import com.railops.repository.TrackRepository;

import java.util.List;

public class TrackConflictService {

    private final TrackRepository repository;
    private final ConflictDetector detector;

    public TrackConflictService(TrackRepository repository, ConflictDetector detector) {
        this.repository = repository;
        this.detector = detector;
    }

    public List<Conflict> findConflicts() {
        return detector.detect(repository.findAllOccupations());
    }
}
```

📄 `src/test/java/com/railops/repository/JdbcTrackRepositoryTest.java`: con una base en memoria,
comprueba que hay **exactamente 2 conflictos**, el primero en la vía `T1` entre `ICE 597` e
`IC 2241`, y el segundo en `T3`. ¿Coincide con lo que predijiste en el paso 1?

---

## Paso 8 · Linux sobre tu propio código (15 min)

```bash
find src -name '*.java' | wc -l                              # cuántos ficheros Java llevas
find src/main -name '*.java' | xargs wc -l | tail -1         # líneas de código de producción
find src/test -name '*.java' | xargs wc -l | tail -1         # líneas de tests
grep -rn "try (" src/main                                    # dónde usas try-with-resources
grep -rln "SQLException" src/main                            # qué ficheros dependen de JDBC
```

¿Qué significan `-r`, `-n` y `-l` en `grep`? Compruébalo con `man grep` (sales con `q`).

---

## Cierre del día

```bash
bash scripts/run-tests.sh
git add . && git commit -m "Day 2: JDBC repositories with H2 integration tests"
git push -u origin dia-2
```

Abre el Pull Request, espera al CI y fusiona.

### Preguntas de repaso (en inglés)

1. What is the difference between `INNER JOIN` and `LEFT JOIN`? Give an example from this database.
2. `WHERE` vs `HAVING`?
3. Why `PreparedStatement` instead of building the SQL string? What is SQL injection?
4. What does try-with-resources guarantee? What happens if you forget to close connections?
5. Why do we wrap `SQLException` in a `RuntimeException`, and why keep the cause?
6. Integration test vs unit test: what does each one catch that the other doesn't?

➡️ Mañana: [Día 3 · Servicios, Mockito y PowerMockito](dia-3.md)
