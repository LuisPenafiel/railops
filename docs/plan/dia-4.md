# Día 4 · La aplicación: terminal, JavaFX, logs y CI

**Objetivo:** juntar todas las piezas en una aplicación que se ejecuta: primero en el terminal,
después con una ventana JavaFX. Analizar sus logs con Linux, completar el CI y preparar la entrevista.

**Tiempo estimado:** 4 horas.

| Bloque | Requisito de la oferta |
|---|---|
| `Application`, FXML, `TableView`, `Task`, CSS | JavaFX |
| Conectar los objetos, logging, `main` | Core Java |
| `tail -f`, `grep`, `awk`, procesos, CI | Linux commands |
| Pitch y preguntas | Communication skills |

```bash
git switch main && git pull
git switch -c dia-4
```

---

## Paso 1 · `AppContext`: conectar las piezas (30 min)

Hasta ahora cada test creaba sus objetos. La aplicación necesita un sitio que los cree **una
vez** y los conecte: la *composition root*. Sin frameworks como Spring, a mano.

📄 `src/main/java/com/railops/AppContext.java`. Cópiala de la solución y léela entera. Fíjate en:

- `System.setProperty(LegacySignalSystem.SIMULATOR_PROPERTY, "true")`: activa el simulador del
  enclavamiento (la "API del fabricante" del día 3).
- `Clock.fixed(... 08:30 ...)`: los datos de ejemplo son de 08:00 a 10:30, así que la app vive
  siempre a las 08:30. ¿Recuerdas por qué el servicio recibía un `Clock`? Aquí se ve la ventaja
  fuera de los tests.
- `configureFileLogging()`: escribe `logs/railops.log` con una línea por evento, en un formato
  pensado para `grep`: `2026-12-21 08:30:00 INFO com.railops.service.DepartureBoardService - DELAY ICE 597 +12min`.
- Los campos son `public final`: es una forma sencilla de exponer los servicios (en un proyecto
  grande usarías getters o un framework de inyección).

---

## Paso 2 · La versión de terminal (40 min)

📄 `src/main/java/com/railops/cli/CliBoard.java`

```java
package com.railops.cli;

import com.railops.AppContext;
import com.railops.model.Departure;

import java.io.PrintStream;
import java.time.LocalTime;

public class CliBoard {

    private final AppContext ctx;
    private final PrintStream out;

    public CliBoard(AppContext ctx, PrintStream out) {
        this.ctx = ctx;
        this.out = out;
    }

    public void print() {
        out.println("RailOps - Berlin Hbf - simulated time " + LocalTime.now(ctx.clock));
        out.println();
        out.printf("%-6s %-6s %-9s %-22s %4s %6s  %-9s%n",
                "PLAN", "REAL", "TRAIN", "DESTINATION", "PL.", "DELAY", "STATUS");
        out.println("-".repeat(72));
        for (Departure d : ctx.boardService.upcomingDepartures(20)) {
            out.printf("%-6s %-6s %-9s %-22s %4d %5s'  %-9s%n",
                    d.getScheduledTime(), d.expectedTime(), d.getTrainNumber(), d.getDestination(),
                    d.getPlatform(), "+" + d.getDelayMinutes(), d.getStatus());
        }
        // TODO 1: los indicadores con ctx.delayAnalyzer.analyze(ctx.boardService.allDepartures())
        // TODO 2: "Average delay by destination" con ctx.boardService.averageDelayByDestination()
        // TODO 3: "Track conflicts: N" y una línea por conflicto con c.describe()
    }
}
```

`%-22s` significa "texto alineado a la izquierda ocupando 22 caracteres" y `%4d` "entero
alineado a la derecha en 4". Es la misma sintaxis que `String.format`.

📄 `src/main/java/com/railops/Launcher.java`, **primera versión, sin JavaFX**:

```java
package com.railops;

import com.railops.cli.CliBoard;

import java.util.Arrays;

public final class Launcher {

    private Launcher() {
    }

    public static void main(String[] args) {
        if (Arrays.asList(args).contains("--cli")) {
            new CliBoard(AppContext.create(), System.out).print();
        } else {
            System.out.println("The JavaFX UI is not ready yet. Use --cli");
        }
    }
}
```

```bash
bash scripts/board-cli.sh
```

✅ Verás el tablero de las 08:30 con 11 salidas, la puntualidad, los retrasos por destino y los 2 conflictos.

---

## Paso 3 · Linux: logs y procesos (40 min)

La app escribe en `logs/railops.log`. El log real de hoy tiene pocas líneas, así que practica
con el de ejemplo, que simula un día entero:

```bash
wc -l docs/sample-logs/railops-sample.log
head -5 docs/sample-logs/railops-sample.log
grep -c " SEVERE " docs/sample-logs/railops-sample.log
grep " CANCEL " docs/sample-logs/railops-sample.log | awk '{print $7, $8}' | sort | uniq -c | sort -rn
bash scripts/analyze-logs.sh
```

Abre `scripts/analyze-logs.sh` y explica en voz alta qué hace cada tubería (`|`). La más
interesante es la de "Top 5 trains": `awk` va sumando minutos por tren en un *array asociativo*
(como un `Map<String, Integer>` de Java).

**Reto:** haz el ejercicio **6.5** de `docs/ejercicios.md`.

**Procesos** (lo usarás en el paso 4 con la app abierta):

```bash
pgrep -af java             # procesos Java y su línea de comandos
ps aux --sort=-%mem | head -5
kill <PID>                 # pide al proceso que termine (SIGTERM)
```

---

## Paso 4 · JavaFX (90 min)

### 4a · Lee la vista

Abre `src/main/resources/ui/departure-board.fxml` (ya está hecho) y `board.css`. Localiza:

- el `BorderPane` y sus zonas `top`, `center`, `right`, `bottom`;
- cada `fx:id` (por ejemplo `table`, `colTrain`, `delaySpinner`): el controlador tendrá un campo
  `@FXML` con **el mismo nombre**;
- cada `onAction="#..."` (por ejemplo `#onReportDelay`): el controlador tendrá un método `@FXML`
  con ese nombre. Si falta, la ventana no arranca y el error lo dice.

### 4b · La aplicación y un controlador mínimo

📄 `src/main/java/com/railops/ui/RailOpsApp.java`

```java
package com.railops.ui;

import com.railops.AppContext;
import javafx.application.Application;
import javafx.fxml.FXMLLoader;
import javafx.scene.Parent;
import javafx.scene.Scene;
import javafx.stage.Stage;

import java.util.Objects;

public class RailOpsApp extends Application {

    @Override
    public void start(Stage stage) throws Exception {
        AppContext ctx = AppContext.create();

        FXMLLoader loader = new FXMLLoader(getClass().getResource("/ui/departure-board.fxml"));
        // El FXML no puede pasar argumentos al constructor del controlador; la "factory" sí.
        loader.setControllerFactory(type -> new DepartureBoardController(ctx));
        Parent root = loader.load();

        Scene scene = new Scene(root, 1100, 680);
        scene.getStylesheets().add(Objects.requireNonNull(getClass().getResource("/ui/board.css")).toExternalForm());
        stage.setTitle("RailOps - Berlin Hbf departure board");
        stage.setScene(scene);
        stage.show();
    }
}
```

📄 `src/main/java/com/railops/ui/DepartureBoardController.java`, **primera versión**: muestra la tabla y nada más.

```java
package com.railops.ui;

import com.railops.AppContext;
import com.railops.model.Departure;
import com.railops.model.DepartureStatus;
import javafx.beans.property.ReadOnlyObjectWrapper;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.fxml.FXML;
import javafx.scene.control.Label;
import javafx.scene.control.ListView;
import javafx.scene.control.Spinner;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;

import java.time.LocalTime;

public class DepartureBoardController {

    private final AppContext ctx;
    private final ObservableList<Departure> rows = FXCollections.observableArrayList();

    @FXML private TableView<Departure> table;
    @FXML private TableColumn<Departure, LocalTime> colScheduled;
    @FXML private TableColumn<Departure, LocalTime> colExpected;
    @FXML private TableColumn<Departure, String> colTrain;
    @FXML private TableColumn<Departure, String> colDestination;
    @FXML private TableColumn<Departure, Integer> colPlatform;
    @FXML private TableColumn<Departure, String> colDelay;
    @FXML private TableColumn<Departure, DepartureStatus> colStatus;

    @FXML private Spinner<Integer> delaySpinner;
    @FXML private Spinner<Integer> platformSpinner;
    @FXML private Label clockLabel;
    @FXML private Label punctualityLabel;
    @FXML private Label avgDelayLabel;
    @FXML private Label maxDelayLabel;
    @FXML private Label cancelledLabel;
    @FXML private Label statusBar;
    @FXML private ListView<String> conflictList;

    public DepartureBoardController(AppContext ctx) {
        this.ctx = ctx;
    }

    /** JavaFX calls this after injecting all @FXML fields. */
    @FXML
    private void initialize() {
        colScheduled.setCellValueFactory(c -> new ReadOnlyObjectWrapper<>(c.getValue().getScheduledTime()));
        colTrain.setCellValueFactory(c -> new ReadOnlyObjectWrapper<>(c.getValue().getTrainNumber()));
        // TODO: el resto de columnas. Retraso: "" si es 0, "+12" si no.
        table.setItems(rows);
        clockLabel.setText("Hora simulada " + LocalTime.now(ctx.clock));
        refresh();
    }

    @FXML
    private void refresh() {
        rows.setAll(ctx.boardService.upcomingDepartures(50));   // de momento, en el hilo de la UI
    }

    @FXML private void onReportDelay() { }
    @FXML private void onCancel() { }
    @FXML private void onChangePlatform() { }
}
```

`ObservableList`: cuando cambia la lista, la `TableView` se repinta sola. `cellValueFactory` le
dice a cada columna qué dato de la fila tiene que mostrar.

Ahora completa `Launcher`: cambia el `else` por `Application.launch(RailOpsApp.class, args);`
(con su `import javafx.application.Application;`).

**Pregunta:** ¿por qué `Launcher` no extiende `Application` y tiene su propio `main`? (Respuesta
en `docs/entrevista.md`, apartado JavaFX.)

### 4c · Verlo en el Codespace

```bash
bash scripts/run-app.sh
```

En VS Code, pestaña **Ports** → icono 🌐 del puerto **6080** → *Connect* (contraseña `vscode`).
La ventana aparece en ese escritorio. Mientras está abierta, en otro terminal: `pgrep -af java`.

### 4d · No bloquear la interfaz: `Task`

Regla de oro de JavaFX: **solo el *JavaFX Application Thread* puede tocar la interfaz**, y no
debe quedarse esperando a la base de datos (la ventana se congelaría). Cambia `refresh()`:

```java
@FXML
private void refresh() {
    Task<List<Departure>> task = new Task<>() {
        @Override
        protected List<Departure> call() {                 // se ejecuta en un hilo aparte
            return ctx.boardService.upcomingDepartures(50);
        }
    };
    task.setOnSucceeded(e -> rows.setAll(task.getValue())); // vuelve al hilo de la UI
    task.setOnFailed(e -> statusBar.setText("Error: " + task.getException().getMessage()));
    Thread worker = new Thread(task, "board-loader");
    worker.setDaemon(true);                                 // no impide cerrar la app
    worker.start();
}
```

Imports nuevos: `javafx.concurrent.Task` y `java.util.List` (en VS Code, `Ctrl+.` sobre el error los añade).

**Reto:** carga también, en el mismo `Task`, los indicadores (`DelayStats`) y los conflictos, y
muéstralos en `punctualityLabel`, `avgDelayLabel`, `maxDelayLabel`, `cancelledLabel` y
`conflictList`. Pista: crea un `record BoardData(List<Departure> departures, DelayStats stats, List<Conflict> conflicts)`
dentro del controlador y haz un `Task<BoardData>`.

### 4e · Los botones

1. Al seleccionar una fila, pon su retraso y su vía en los spinners:
   `table.getSelectionModel().selectedItemProperty().addListener((obs, old, sel) -> { ... })`.
2. `onReportDelay`: `ctx.boardService.reportDelay(seleccionada.getId(), delaySpinner.getValue())`,
   mensaje en `statusBar` y `refresh()`. Si lanza una excepción, muéstrala con
   `new Alert(Alert.AlertType.WARNING, ex.getMessage()).show()`.
3. `onCancel`: igual con `cancel`.
4. `onChangePlatform`: `ctx.platformChangeService.changePlatform(...)` y sustituye la fila en
   `rows`. Prueba con la vía 7: el simulador la tiene en obras.
5. Si no hay fila seleccionada, escribe un aviso en `statusBar` y no hagas nada más.

Imports nuevos: `javafx.scene.control.Alert` y, en el paso siguiente, `javafx.scene.control.TableRow`.

Mientras pruebas los botones, sigue el log en otro terminal:

```bash
tail -f logs/railops.log
```

### 4f · Colores por estado

Con un `rowFactory`, añade la clase CSS `cancelled` a las filas canceladas y `delayed` a las que
llevan más de 5 minutos de retraso (las reglas ya están en `board.css`):

```java
table.setRowFactory(tv -> new TableRow<>() {
    @Override
    protected void updateItem(Departure d, boolean empty) {
        super.updateItem(d, empty);
        getStyleClass().removeAll("delayed", "cancelled");   // las filas se reutilizan: limpia siempre
        // TODO
    }
});
```

---

## Paso 5 · Completar el CI (15 min)

En `.github/workflows/ci.yml`, sustituye el comentario `# Day 4: ...` por:

```yaml
      - name: Smoke test - terminal departure board (no display needed)
        run: bash scripts/board-cli.sh

      - name: SQL practice queries run without errors
        run: bash scripts/db-shell.sh -f sql/practica.sql > /dev/null

      - name: Log analysis script
        run: bash scripts/analyze-logs.sh docs/sample-logs/railops-sample.log
```

El orden importa: `board-cli.sh` crea la base de datos que necesita `db-shell.sh`.

```bash
git add . && git commit -m "Day 4: CLI, JavaFX UI and full CI pipeline"
git push -u origin dia-4
```

Abre el Pull Request y mira la pestaña **Actions**: cada paso en verde.

---

## Paso 6 · Preparar la entrevista (45 min)

1. Lee `docs/entrevista.md` entero.
2. **Pitch:** graba con el móvil la presentación del proyecto en inglés (2 minutos). Escúchala y
   repítela hasta que salga sin leer.
3. Repasa las preguntas de repaso de los 4 días **en voz alta, en inglés**. Las que no sepas
   contestar en 30 segundos, apúntalas y vuelve al día correspondiente.
4. Prepara 3 historias STAR (el apartado del final de `entrevista.md`).
5. Añade a tu CV o LinkedIn el enlace al repositorio con una línea:
   *"RailOps: Java 17 / JavaFX departure board with JDBC + H2, JUnit 5, Mockito and PowerMockito tests, CI on GitHub Actions."*

### Preguntas de repaso (en inglés)

1. What is the JavaFX Application Thread? How do you run slow work without freezing the UI?
2. What is the difference between `Platform.runLater` and a `Task`?
3. How are FXML elements connected to the controller?
4. What is a composition root and why build the object graph in one place?
5. How would you find the 5 most delayed trains in a log file using only the shell?
6. What does your CI pipeline check, and why run it on every pull request?

---

## Y después

Has terminado los 4 días. Los ejercicios de `docs/ejercicios.md` que no hayas hecho son buenos
para seguir practicando, sobre todo:

- **1.2** distancia mínima entre trenes (algoritmos),
- **3.2** quitar PowerMock con inyección de dependencias (diseño, la pregunta estrella),
- **4.1** filtro por destino con `FilteredList` (JavaFX).
