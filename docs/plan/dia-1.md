# Día 1 · Core Java y JUnit 5

**Objetivo:** escribir el modelo del dominio (salidas de trenes y ocupación de vías) y los dos
cálculos principales: los indicadores de puntualidad y el detector de conflictos de vía.
Todo probado con JUnit 5.

**Tiempo estimado:** 3–4 horas.
**Al terminar tendrás:** 7 clases y unos 20 tests en verde.

| Bloque | Requisito de la oferta |
|---|---|
| Enum, clase inmutable, records | Core Java |
| `equals`/`hashCode`, excepciones, `java.time` | Core Java |
| `@Test`, `assertThrows`, `@ParameterizedTest`, `assertAll` | JUnit |
| Algoritmo de conflictos | Problem-solving and analytical skills |

> **Si te atascas:** cada clase está terminada en `railops.zip` (la solución), en la misma ruta.
> Intenta cada paso sin mirar al menos 15 minutos antes de abrirla.

---

## Paso 0 · Preparar el entorno (30 min)

1. Sube el proyecto a GitHub y abre el Codespace (README, apartados 1 y 2).
2. En el terminal del Codespace:

   ```bash
   java -version          # debe decir 17
   mvn -v
   bash scripts/run-tests.sh
   ```

   Aún no hay código, así que Maven dirá *No tests to run* y terminará con `BUILD SUCCESS`.

3. Crea la rama del día:

   ```bash
   git switch -c dia-1
   ```

4. Abre `pom.xml` y localiza las dependencias. Responde por escrito:
   - ¿Qué significa `<scope>test</scope>`?
   - ¿Por qué hay dos versiones de JUnit (4 y 5)? Pista: busca `junit-vintage-engine`.
   - ¿Para qué sirve el `argLine` del `maven-surefire-plugin`?

Todos los ficheros Java de hoy van en `src/main/java/com/railops/model/` y
`src/main/java/com/railops/service/`. Los tests, en la misma ruta bajo `src/test/java/`.
En VS Code: clic derecho en la carpeta → *New File* → escribe la ruta completa, por ejemplo
`src/main/java/com/railops/model/DepartureStatus.java`, y se crean las carpetas.

---

## Paso 1 · `DepartureStatus`: un enum con comportamiento (15 min)

📄 `src/main/java/com/railops/model/DepartureStatus.java`

```java
package com.railops.model;

public enum DepartureStatus {
    ON_TIME,
    DELAYED,
    CANCELLED,
    DEPARTED;

    /** A departure that is cancelled or already gone can no longer be changed. */
    public boolean isFinal() {
        return this == CANCELLED || this == DEPARTED;
    }
}
```

**Concepto:** un `enum` en Java es una clase. Puede tener métodos, campos y constructores.
Aquí la regla "¿se puede modificar esta salida?" vive junto al dato, no repartida por el código
con `if (status == ... || status == ...)`.

---

## Paso 2 · `Departure`: una clase inmutable (60 min)

Es la clase central: una fila del tablero de salidas.

📄 `src/main/java/com/railops/model/Departure.java`. Empieza con este esqueleto:

```java
package com.railops.model;

import java.time.LocalTime;
import java.util.Objects;

public final class Departure {

    /** Trains up to this many minutes late still count as punctual. */
    public static final int PUNCTUALITY_THRESHOLD_MINUTES = 5;

    private final int id;
    private final String trainNumber;
    private final String destination;
    private final int platform;
    private final LocalTime scheduledTime;
    private final int delayMinutes;
    private final DepartureStatus status;

    public Departure(int id, String trainNumber, String destination, int platform,
                     LocalTime scheduledTime, int delayMinutes, DepartureStatus status) {
        if (delayMinutes < 0) {
            throw new IllegalArgumentException("delayMinutes must be >= 0 but was " + delayMinutes);
        }
        // TODO: lanzar IllegalArgumentException si platform <= 0
        this.id = id;
        this.trainNumber = Objects.requireNonNull(trainNumber, "trainNumber");
        // TODO: el resto de campos (usa requireNonNull en los objetos)
    }

    // TODO: getters (getId, getTrainNumber, getDestination, getPlatform,
    //       getScheduledTime, getDelayMinutes, getStatus)
}
```

Ahora añade tú estos métodos:

| Método | Qué hace |
|---|---|
| `LocalTime expectedTime()` | hora programada + retraso. Pista: `scheduledTime.plusMinutes(...)` |
| `boolean isPunctual()` | `true` si **no** está cancelado y el retraso es ≤ `PUNCTUALITY_THRESHOLD_MINUTES` |
| `Departure withDelay(int newDelay)` | devuelve una **nueva** `Departure` con ese retraso; estado `DELAYED` si es > 0, `ON_TIME` si es 0 |
| `Departure withPlatform(int newPlatform)` | nueva `Departure` con otra vía (la usarás el día 3) |
| `Departure withStatus(DepartureStatus s)` | nueva `Departure` con otro estado |
| `equals`, `hashCode`, `toString` | compara **todos** los campos. Pista: `Objects.hash(...)` y `if (!(o instanceof Departure other)) return false;` |

**Conceptos para entender (y explicar en la entrevista):**
- **Inmutable:** clase `final`, campos `private final`, sin setters. Para "cambiar" algo se crea
  un objeto nuevo (`withX`). Ventajas: se puede compartir entre hilos sin sincronizar, y nadie
  te cambia el objeto por detrás.
- **Validar en el constructor:** si el objeto existe, es válido. Es *fail fast*.
- **Contrato `equals`/`hashCode`:** si `a.equals(b)`, entonces `a.hashCode() == b.hashCode()`.
  Si lo rompes, `HashSet` y `HashMap` dejan de encontrar tus objetos.

---

## Paso 3 · Tu primer test con JUnit 5 (45 min)

📄 `src/test/java/com/railops/model/DepartureTest.java`

```java
package com.railops.model;

import org.junit.jupiter.api.Test;

import java.time.LocalTime;

import static org.junit.jupiter.api.Assertions.assertEquals;

class DepartureTest {

    private static Departure departure(LocalTime time, int delay, DepartureStatus status) {
        return new Departure(1, "ICE 597", "München Hbf", 2, time, delay, status);
    }

    @Test
    void expectedTimeAddsDelayToScheduledTime() {
        Departure d = departure(LocalTime.of(8, 28), 12, DepartureStatus.DELAYED);
        assertEquals(LocalTime.of(8, 40), d.expectedTime());
    }
}
```

Ejecútalo:

```bash
bash scripts/run-tests.sh DepartureTest
```

✅ Debe salir `tests=1 failures=0`. Rompe el código a propósito (por ejemplo, `plusMinutes(delayMinutes + 1)`),
ejecuta otra vez, lee el mensaje de error y deshaz el cambio. **Tienes que ver un test en rojo
antes de fiarte de que funciona.**

Ahora escribe tú estos tests en la misma clase:

1. **Medianoche:** 23:50 con 20 minutos de retraso → 00:10.
2. **Puntualidad, parametrizado.** Un solo método que se ejecuta 4 veces:

   ```java
   @ParameterizedTest(name = "{0} min late -> punctual={1}")
   @CsvSource({"0, true", "5, true", "6, false", "30, false"})
   void punctualityUsesFiveMinuteThreshold(int delay, boolean punctual) {
       // TODO
   }
   ```
   Imports: `org.junit.jupiter.params.ParameterizedTest` y `org.junit.jupiter.params.provider.CsvSource`.
3. **Un tren cancelado nunca es puntual** (`assertFalse`).
4. **`withDelay` devuelve otro objeto** (`assertNotSame`). El original no cambia, el nuevo
   tiene estado `DELAYED`, y `withDelay(0)` vuelve a `ON_TIME`. Agrúpalo con `assertAll(...)`.
5. **Valores inválidos:** retraso negativo, vía 0 y número de tren `null`. Usa
   `assertThrows(IllegalArgumentException.class, () -> ...)`.

✅ `bash scripts/run-tests.sh DepartureTest` → 9 tests en verde (el parametrizado cuenta como 4).

Guarda el progreso:

```bash
git add . && git commit -m "Day 1: Departure model with tests"
```

---

## Paso 4 · Records: `TrackOccupation`, `Conflict`, `DelayStats` (40 min)

Un `record` (Java 16+) es una clase inmutable de datos: el compilador genera el constructor,
los accesores, `equals`, `hashCode` y `toString`.

📄 `model/TrackOccupation.java`: un tren ocupa un tramo de vía durante `[from, to)`.

```java
package com.railops.model;

import java.time.LocalTime;
import java.util.Objects;

public record TrackOccupation(String trackId, String trainNumber, LocalTime from, LocalTime to) {

    public TrackOccupation {          // constructor "compacto": solo validación
        Objects.requireNonNull(trackId, "trackId");
        Objects.requireNonNull(trainNumber, "trainNumber");
        Objects.requireNonNull(from, "from");
        Objects.requireNonNull(to, "to");
        if (!to.isAfter(from)) {
            throw new IllegalArgumentException("'to' must be after 'from' for " + trainNumber + " on " + trackId);
        }
    }

    public boolean overlaps(TrackOccupation other) {
        // TODO
    }
}
```

**Reto `overlaps`:** dos intervalos se solapan si están en la **misma vía** y cada uno empieza
antes de que termine el otro. Dibújalo antes de programarlo:

```
A  |--------|                 A  |------|
B        |--------|   sí      B         |------|   no (se tocan: uno sale 08:10, otro entra 08:10)
```

Los intervalos son *semiabiertos* `[from, to)`: el final no cuenta.

📄 `src/test/java/com/railops/model/TrackOccupationTest.java`: escribe 4 tests (solapan, se tocan,
vías distintas, `to` no posterior a `from` lanza excepción).

📄 `model/Conflict.java` y `model/DelayStats.java`:

```java
package com.railops.model;

/** Two trains scheduled on the same track segment at overlapping times. */
public record Conflict(TrackOccupation first, TrackOccupation second) {

    public String trackId() {
        return first.trackId();
    }

    public String describe() {
        return String.format("Track %s: %s (%s-%s) overlaps %s (%s-%s)",
                trackId(),
                first.trainNumber(), first.from(), first.to(),
                second.trainNumber(), second.from(), second.to());
    }
}
```

```java
package com.railops.model;

/** Aggregated KPIs for a set of departures. */
public record DelayStats(int totalDepartures, int cancelled, double averageDelayMinutes,
                         int maxDelayMinutes, double punctualityPercent) {
}
```

---

## Paso 5 · `DelayAnalyzer`: los indicadores del día (40 min)

📄 `src/main/java/com/railops/service/DelayAnalyzer.java`

```java
package com.railops.service;

import com.railops.model.DelayStats;
import com.railops.model.Departure;

import java.util.List;

public class DelayAnalyzer {

    public DelayStats analyze(List<Departure> departures) {
        // TODO
    }
}
```

**Especificación:**
- Lista vacía → `new DelayStats(0, 0, 0.0, 0, 100.0)`.
- `totalDepartures`: todas. `cancelled`: las `CANCELLED`.
- `averageDelayMinutes` y `maxDelayMinutes`: solo de las **no** canceladas. Si todas están
  canceladas, la media es 0.
- `punctualityPercent`: puntuales / **total** × 100 (los cancelados cuentan como no puntuales,
  como en las estadísticas oficiales).
- Redondea la media y el porcentaje a 1 decimal: `Math.round(v * 10.0) / 10.0`.

Escríbelo primero con un bucle `for`. Cuando funcione, intenta una versión con streams y
decide cuál se lee mejor (no hay respuesta única; lo importante es saber justificarlo).

📄 `src/test/java/com/railops/service/DelayAnalyzerTest.java`. Casos:

| Entrada | Resultado esperado |
|---|---|
| lista vacía | `DelayStats(0, 0, 0.0, 0, 100.0)` |
| retrasos 0, 4, 10 + 1 cancelado | total 4, cancelados 1, media 4.7, máximo 10, puntualidad 50.0 |
| solo 1 cancelado | media 0.0, puntualidad 0.0 |

Calcula a mano el segundo caso antes de ejecutar el test. Para comparar `double` usa
`assertEquals(4.7, stats.averageDelayMinutes(), 1e-9)`.

---

## Paso 6 · `ConflictDetector`: el problema de algoritmos (60 min)

Dada una lista de ocupaciones de vía, devuelve todos los pares que se solapan.
Es el tipo de problema de "analytical skills" que puede salir en una prueba técnica.

📄 `src/main/java/com/railops/service/ConflictDetector.java`

```java
public List<Conflict> detect(List<TrackOccupation> occupations)
```

### 6a · Primero los tests

📄 `src/test/java/com/railops/service/ConflictDetectorTest.java`. Escribe estos casos **antes** del código:

1. Lista vacía → sin conflictos.
2. Dos trenes consecutivos (08:00–08:10 y 08:10–08:20) → sin conflictos.
3. Solapados y en orden inverso en la lista → 1 conflicto, con `first` el que empieza antes.
4. Un mercancías de 08:00 a 09:00 y dos regionales dentro → 2 conflictos, los dos con el mercancías.
5. Mismo horario en vías distintas → sin conflictos.

### 6b · Versión sencilla, O(n²)

Dos bucles anidados que comparan cada par (`i < j`) con `overlaps`. Ordena antes la lista por
hora de inicio para que `first` sea siempre el que empieza antes.
Cuidado: `List.of(...)` es inmutable, así que copia la lista antes de ordenarla
(`new ArrayList<>(occupations)`). ✅ Tests en verde → **commit**.

### 6c · Refactor a barrido (*sweep line*), O(n log n + k)

1. Agrupa por vía: `Collectors.groupingBy(TrackOccupation::trackId, TreeMap::new, Collectors.toList())`
   (`TreeMap` deja las vías ordenadas, así el resultado es predecible).
2. En cada vía, ordena por `from`.
3. Recorre manteniendo una lista `active` de ocupaciones que siguen "abiertas":
   - quita de `active` las que terminan antes o justo cuando empieza la actual
     (`active.removeIf(a -> !a.to().isAfter(current.from()))`);
   - cada una que quede en `active` está en conflicto con la actual;
   - añade la actual a `active`.

Los tests no cambian. Si siguen en verde, el refactor es correcto: **para esto sirven los tests**.

**Para la entrevista:** explica en inglés por qué la segunda versión es más rápida con miles de
ocupaciones y en qué caso las dos son igual de lentas (pista: todas solapan con todas, k = n²).

---

## Cierre del día (15 min)

```bash
bash scripts/run-tests.sh          # todo en verde
git add . && git commit -m "Day 1: delay stats and conflict detector"
git push -u origin dia-1
```

En GitHub, abre un **Pull Request** de `dia-1` a `main`, mira cómo el CI ejecuta los tests y
fusiónalo. Así trabajan casi todos los equipos.

### Preguntas de repaso (respóndelas en voz alta, en inglés)

1. Why is `Departure` immutable, and how do you "change" the delay?
2. What is the `equals`/`hashCode` contract and what breaks if you violate it?
3. What does a `record` generate for you? When would you *not* use one?
4. What is the difference between `assertEquals` and `assertSame`?
5. Describe the sweep-line algorithm and its complexity.

➡️ Mañana: [Día 2 · SQL y JDBC](dia-2.md)
