# Preparación de la entrevista

Preguntas típicas para este puesto, con la respuesta corta y dónde verlo en el proyecto.
La entrevista será probablemente en inglés (equipo internacional), así que los términos
clave van en inglés.

## Pitch del proyecto (2 minutos, en inglés)

> I built RailOps to practise the stack in your job description. It's a departure board for
> Berlin Hbf in Java 17 with a JavaFX UI, an H2 database accessed with plain JDBC, and a
> conflict detector that finds two trains booked on the same track section at overlapping
> times, using a sweep-line algorithm instead of comparing every pair.
> Tests use JUnit 5 and Mockito for the services, a real in-memory database for the SQL,
> and JUnit 4 with PowerMockito for a deliberately "legacy" class that calls a static
> interlocking API and creates its own audit writer with `new`. I also wrote the refactoring
> that removes the need for PowerMock. It all runs in GitHub Codespaces with a CI pipeline.

## Mockito

| Pregunta | Respuesta corta | En el proyecto |
|---|---|---|
| Mock vs spy | Un *mock* es un objeto falso, todo devuelve valores por defecto salvo lo que configures. Un *spy* envuelve un objeto real: ejecuta el código real pero registra las llamadas. | `TrackConflictServiceTest` (`@Spy ConflictDetector`) |
| `@InjectMocks` | Crea la clase bajo test e inyecta los `@Mock` por constructor, setter o campo. | `JdbcDepartureRepositoryMockTest` |
| `when().thenReturn()` vs `doReturn().when()` | El segundo no llama al método real: necesario con spies y con métodos `void` (`doThrow`). | Ejercicio 2.3 |
| Verificar llamadas | `verify(mock).metodo(args)`, `times(n)`, `never()`, `verifyNoInteractions`, `InOrder` | `DepartureBoardServiceTest` |
| `ArgumentCaptor` | Captura el argumento real para hacer asserts sobre él. | aviso de retraso en `DepartureBoardServiceTest` |
| `UnnecessaryStubbingException` | Con `MockitoExtension` (strict stubs), un `when` que el test no usa falla: mantiene los tests limpios. | |
| ¿Por qué un `Clock` inyectado? | Para que el test no dependa de la hora real (tests deterministas). | `DepartureBoardService` |

## PowerMockito

- **Qué hace:** usa su propio classloader y reescribe el bytecode (Javassist) de las clases de
  `@PrepareForTest`. Así puede simular métodos `static`, clases `final`, métodos `private` y
  constructores (`whenNew`).
- **Cómo se usa:** `@RunWith(PowerMockRunner.class)` + `@PrepareForTest({ClaseConStatic.class, ClaseQueHaceNew.class})`.
  Ojo: para `whenNew` hay que preparar la clase **que hace el `new`**, no solo la que se instancia.
- **Inconvenientes:** solo JUnit 4 (en JUnit 5 corre con el *vintage engine*), lento, conflictos con
  JaCoCo, problemas con los módulos de Java 9+ (de ahí los `--add-opens` en el `pom.xml`) y sin
  versiones nuevas desde la 2.0.9 (2020). Además solo funciona con Mockito 2/3, por eso el proyecto
  usa Mockito 3.12.
- **Alternativa moderna:** Mockito 3.4+ con *inline mock maker* tiene `mockStatic` y
  `mockConstruction`; desde Mockito 5 es el comportamiento por defecto y también simula clases `final`.
- **La respuesta que gusta oír:** PowerMock es una herramienta para poner bajo test código legacy que
  todavía no puedes cambiar. La solución de fondo es inyección de dependencias (ejercicio 3.2).

## JUnit 4 vs JUnit 5

| JUnit 4 | JUnit 5 (Jupiter) |
|---|---|
| `@Before`, `@After` | `@BeforeEach`, `@AfterEach` |
| `@BeforeClass` | `@BeforeAll` |
| `@Test(expected = X.class)` | `assertThrows(X.class, () -> ...)` |
| `@RunWith(...)` | `@ExtendWith(...)` |
| `@Ignore` | `@Disabled` |
| Parameterized runner | `@ParameterizedTest` + `@CsvSource`, `@ValueSource`... |
| | `@Nested`, `@DisplayName`, `assertAll` |

## JavaFX

- **Ciclo de vida:** `init()` → `start(Stage)` → `stop()`. `Launcher` no extiende `Application`
  para evitar el error *"JavaFX runtime components are missing"* al arrancar desde el classpath.
- **JavaFX Application Thread:** solo ese hilo puede tocar la UI. El trabajo lento (SQL, red) va a
  un `Task` en otro hilo, y el resultado vuelve en `setOnSucceeded` o con `Platform.runLater`.
  Ver `DepartureBoardController.refresh()`.
- **FXML + controlador:** el layout en `departure-board.fxml`, la lógica en el controlador, los
  `@FXML` enlazan por `fx:id`. La *controller factory* permite inyectar dependencias por constructor.
- **Properties y bindings:** `ObservableList` actualiza la `TableView` sola; `cellValueFactory`
  dice qué valor muestra cada columna; `rowFactory` para estilos por fila.
- **CSS:** `board.css`, con clases de estilo añadidas a las filas según el estado.

## Core Java

- **Inmutabilidad:** `Departure` es `final`, con campos `final` y métodos `withX` que devuelven
  una copia. Es thread-safe sin sincronizar.
- **`equals`/`hashCode`:** si dos objetos son `equals`, deben tener el mismo `hashCode`; si no,
  `HashMap`/`HashSet` fallan.
- **Records** (Java 16+): `TrackOccupation`, `Conflict`, `DelayStats`. Validación en el
  constructor compacto.
- **Excepciones:** `SQLException` (checked) se envuelve en `DataAccessException` (unchecked)
  conservando la causa.
- **try-with-resources:** cierra `Connection`, `PreparedStatement` y `ResultSet` aunque haya
  excepción (lo verifica `JdbcDepartureRepositoryMockTest`).
- **Complejidad:** `ConflictDetector` hace O(n log n + k) frente a O(n²) de comparar todos los pares.
- **`java.time`:** `LocalTime`, `Clock`, `Duration`, en lugar de `Date`/`Calendar`.

## SQL

- Tipos de JOIN (INNER, LEFT, self-join en `sql/practica.sql` consulta 7), `GROUP BY` + `HAVING`,
  subconsultas, funciones de ventana (`RANK() OVER (PARTITION BY ...)`).
- Índices: `idx_departures_time` acelera los `ORDER BY scheduled_time`.
- `PreparedStatement` evita la SQL injection y permite reutilizar el plan de ejecución.
- Transacciones y ACID: `sql/transacciones.sql` (`ROLLBACK`).

## Dominio ferroviario (el "plus" de la oferta)

| Término | Qué es |
|---|---|
| Interlocking / Stellwerk / enclavamiento | Sistema de seguridad que solo permite fijar itinerarios compatibles (agujas y señales) para que dos trenes no entren en conflicto. |
| Signal aspect | Lo que muestra la señal (parada, vía libre, precaución...). |
| Track circuit / axle counter | Formas de detectar si un tramo de vía está ocupado. |
| Block section | Tramo en el que solo puede haber un tren a la vez. |
| Headway | Separación mínima entre trenes consecutivos (ejercicio 1.2). |
| ETCS / ERTMS | Sistema europeo de control de trenes; CBTC es su equivalente típico en metro. |
| SIL 4, EN 50126/50128/50129 | Normas de seguridad funcional del software y sistemas ferroviarios (desde 2023 EN 50716 sustituye a EN 50128). Explican por qué se exige tanto testing y trazabilidad. |
| Puntualidad | En Deutsche Bahn un tren cuenta como puntual con menos de 6 minutos de retraso; el proyecto usa ≤ 5 min. |

## Preguntas de comportamiento

Prepara 3 historias con el formato **STAR** (Situation, Task, Action, Result): un bug difícil que
resolviste (problem-solving), un desacuerdo técnico con un compañero (communication) y algo que
aprendiste rápido. Este proyecto sirve como tercera historia.
