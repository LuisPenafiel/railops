# RailOps 🚆 · Plan de 4 días

Proyecto de práctica para una oferta de **Java Developer** en el sector ferroviario.
Lo construyes tú, paso a paso, en 4 días: Core Java, JavaFX, JUnit con Mockito y PowerMockito,
SQL y Linux, todo dentro de **GitHub Codespaces**.

Al final tendrás un tablero de salidas de Berlin Hbf con interfaz JavaFX, base de datos H2,
un detector de conflictos de vía y una batería de tests, con integración continua en GitHub Actions.

## El plan

| Día | Tema | Qué escribes | Guía |
|---|---|---|---|
| 1 | Core Java + JUnit 5 | modelo inmutable, records, indicadores de puntualidad, algoritmo de conflictos | [dia-1.md](docs/plan/dia-1.md) |
| 2 | SQL + JDBC + Linux | consultas en el terminal, repositorios JDBC, tests de integración con H2 | [dia-2.md](docs/plan/dia-2.md) |
| 3 | Mockito + PowerMockito | servicio de negocio, tests con mocks, código legacy con `static` y `new` | [dia-3.md](docs/plan/dia-3.md) |
| 4 | JavaFX + app + CI | versión de terminal, ventana JavaFX, análisis de logs, CI completo, entrevista | [dia-4.md](docs/plan/dia-4.md) |

Cada día son unas 3–4 horas. Cada guía tiene pasos con el código que escribes, retos marcados
con `TODO`, comprobaciones (✅) y preguntas de repaso en inglés para la entrevista.

**La solución:** guarda `railops.zip` (el proyecto completo) fuera de este repositorio. Cuando te
atasques, abre allí el mismo fichero. Intenta cada reto al menos 15 minutos antes de mirarla.

## Qué hay ya hecho

Lo que no aporta aprendizaje o es configuración ya está preparado:

- `pom.xml`: dependencias y plugins de Maven;
- `.devcontainer/`: el entorno de Codespaces (Java 17, Maven y un escritorio para ver JavaFX);
- `src/main/resources/`: el esquema y los datos SQL, la vista FXML y el CSS;
- `scripts/`: utilidades de terminal;
- `sql/`: consultas de práctica;
- `docs/`: ejercicios extra, preparación de la entrevista, chuleta de Linux y un log de ejemplo.

El código Java (`src/main/java` y `src/test/java`) lo escribes tú.

## 1. Subirlo a tu GitHub

**Desde tu ordenador** (con `git` y, si lo tienes, [GitHub CLI](https://cli.github.com/)):

```bash
unzip railops-inicio.zip && cd railops
git init -b main
git add .
git commit -m "Initial commit: RailOps starter"
gh repo create railops --public --source=. --push     # o --private
```

Sin `gh`: crea un repositorio vacío llamado `railops` en github.com/new (sin README) y luego
`git remote add origin https://github.com/TU_USUARIO/railops.git && git push -u origin main`.

**Solo con el navegador:** crea el repositorio vacío y pulsa *Code → Codespaces → Create
codespace on main*. Arrastra `railops-inicio.zip` al explorador de archivos de VS Code y en el
terminal ejecuta:

```bash
unzip railops-inicio.zip && cp -r railops/. . && rm -rf railops railops-inicio.zip
git add . && git commit -m "Initial commit" && git push
```

Después pulsa `F1` y ejecuta **Codespaces: Rebuild Container** para aplicar `.devcontainer/`.

## 2. Abrirlo en Codespaces

**Code → Codespaces → Create codespace on main.** La primera vez tarda unos minutos en
instalar todo y descargar las dependencias. Luego empieza por [el día 1](docs/plan/dia-1.md).

## Scripts

| Script | Qué hace | Funciona desde |
|---|---|---|
| `bash scripts/run-tests.sh [Clase]` | ejecuta los tests y resume los resultados | día 1 |
| `bash scripts/init-db.sh` | crea la base de datos desde los ficheros SQL | día 2 |
| `bash scripts/db-shell.sh` | consola SQL (`-f fichero.sql` para ejecutar un fichero) | día 2 |
| `bash scripts/reset-db.sh` | borra la base de datos | día 2 |
| `bash scripts/analyze-logs.sh` | informe del log con `grep`/`awk`/`sort`/`uniq` | siempre (log de ejemplo) |
| `bash scripts/board-cli.sh` | tablero en el terminal | día 4 |
| `bash scripts/run-app.sh` | ventana JavaFX (se ve en el puerto 6080, contraseña `vscode`) | día 4 |

## Forma de trabajar

Una rama por día (`dia-1`, `dia-2`...), commits pequeños, y al final del día un Pull Request a
`main` con el CI de GitHub Actions en verde. Así trabaja casi cualquier equipo, y es algo que
puedes contar en la entrevista.
