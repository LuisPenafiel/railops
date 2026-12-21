# Linux: chuleta aplicada al proyecto

Todo se puede probar en el terminal del Codespace (Debian, bash).

## Moverse y mirar

| Comando | Para qué | Ejemplo en este proyecto |
|---|---|---|
| `pwd`, `ls -la`, `cd` | dónde estoy, qué hay | `ls -la scripts/` (fíjate en los permisos `x`) |
| `tree -L 3` / `find` | estructura | `find src -name '*Test.java'` |
| `cat`, `less`, `head`, `tail` | leer ficheros | `head -20 docs/sample-logs/railops-sample.log` |
| `tail -f` | seguir un log en vivo | `tail -f logs/railops.log` |
| `wc -l` | contar líneas | `wc -l docs/sample-logs/railops-sample.log` |
| `du -sh`, `df -h` | espacio en disco | `du -sh ~/.m2` (dependencias de Maven) |

## Buscar y filtrar

```bash
grep -rn "PowerMockito" src/test                 # dónde se usa
grep -c " SEVERE " docs/sample-logs/*.log        # cuántos errores
grep -E " (WARNING|SEVERE) " docs/sample-logs/railops-sample.log | less
awk '{print $3}' docs/sample-logs/railops-sample.log | sort | uniq -c | sort -rn   # líneas por nivel
cut -c12-13 docs/sample-logs/railops-sample.log | sort | uniq -c                    # por hora
sed -n '10,20p' src/main/resources/db/data.sql   # líneas 10 a 20
```

## Procesos y red

```bash
pgrep -af java          # procesos Java con su línea de comandos
ps aux --sort=-%mem | head -5
kill <PID>              # SIGTERM: pide terminar (la JVM ejecuta los shutdown hooks)
kill -9 <PID>           # SIGKILL: muerte inmediata, sin limpiar
ss -ltnp                # puertos abiertos (verás el 6080 del escritorio noVNC)
top / htop              # uso de CPU y memoria (q para salir)
```

## Permisos

```bash
ls -l scripts/run-tests.sh      # -rwxr-xr-x  -> propietario rwx, grupo r-x, otros r-x
chmod +x scripts/*.sh           # hacer ejecutables
chmod 644 fichero               # rw-r--r--
```

## Redirecciones y tuberías

```bash
bash scripts/board-cli.sh > tablero.txt 2> errores.txt   # stdout y stderr a ficheros distintos
bash scripts/run-tests.sh 2>&1 | tee test-output.txt     # ver y guardar a la vez
bash scripts/run-tests.sh && echo OK || echo FALLO       # encadenar según el código de salida
echo $?                                                  # código de salida del último comando
```

## Variables y entorno

```bash
echo $JAVA_HOME; java -version; mvn -v
export DISPLAY=:1               # pantalla X que usa JavaFX en el Codespace
env | grep -i java
```

## Git desde el terminal

```bash
git status
git switch -c ejercicio-1-2
git add -p                      # añadir cambios por trozos, revisándolos
git commit -m "Add minimum headway to ConflictDetector"
git push -u origin ejercicio-1-2
git log --oneline --graph -10
```
