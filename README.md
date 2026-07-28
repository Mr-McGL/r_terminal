**IMPORTANTE**: Este repositorio deberia dejarse, todo el codigo esta en 'r-utils'


# R Terminal App

Aplicación de terminal autocontenida que abre una consola interactiva de R.

El paquete final incluye el runtime de R y sus dependencias dentro de una carpeta `env`, junto con un launcher para iniciar R directamente.

## Requisitos en la máquina de construcción

La máquina donde se crea el paquete necesita:

- Micromamba

Dependencias extra:

- Windows: PowerShell (incluido normalmente)
- Linux: `bash`, `zip` y `unzip`


Opcionalmente:

- El entorno `r-terminal-app` se crea automáticamente si no existe
- El entorno `pack-tools` se crea automáticamente si no existe


## Estructura del proyecto

```text
r_terminal/
  README.md
  build_linux_package.sh
  build_windows_package.ps1
  resources/
    conda_env/
      r-terminal-app-minimal.yml
      pack-tools.yml
    scripts/
      run_r_console.bat_
      run_r_console.sh_
```

## Creación del paquete

### Windows

```ps
.\build_windows_package.ps1
```

Genera:

```text
dist\r-terminal-app-win.zip
```

### Linux

```bash
./build_linux_package.sh
```

Genera:

```text
dist/r-terminal-app-linux.zip
```

### Información sobre el empaquetado

- Si `r-terminal-app` no existe, se crea temporalmente desde `resources/conda_env/r-terminal-app-minimal.yml`.
- Si `pack-tools` no existe, se crea temporalmente desde `resources/conda_env/pack-tools.yml`.
- Al terminar (incluyendo fallo), los scripts borran cualquier entorno temporal creado por el propio script.
- Al terminar, limpian índices, archivos descargados y bloqueos de micromamba, conservando los paquetes que podrían estar enlazados desde otros entornos.
- En Linux puedes forzar la ruta del entorno con `ENV_PATH=/ruta/al/env/r-terminal-app ./build_linux_package.sh`.

## Uso del paquete (usuario)

1. Descomprime el zip generado para tu sistema operativo.
2. Abre una terminal dentro de la carpeta descomprimida.
3. Ejecuta el launcher correspondiente.

**Windows**:

```ps
run_r_console.bat
```

**Linux**:

```bash
./run_r_console.sh
```

## Instalación y desinstalación manual de entornos

Archivos YAML usados:

```text
resources/conda_env/r-terminal-app-minimal.yml
resources/conda_env/pack-tools.yml
```

Instalación manual:

```bash
micromamba env create -n r-terminal-app -f resources/conda_env/r-terminal-app-minimal.yml
micromamba env create -n pack-tools -f resources/conda_env/pack-tools.yml
```

Desinstalación manual:

```bash
micromamba env remove -n r-terminal-app -y
micromamba env remove -n pack-tools -y
```

### Información sobre el entorno `r-terminal-app`:

Contiene `r-base` y el runtime mínimo de Python que necesita `conda-unpack` para hacer portable el entorno. Se puede modificar para incluir paquetes más completos como `r-recommended` o `r-essentials`.


## Lanzamiento manual de R (sin launcher)

### Windows (PowerShell)

```ps
$envPath = "$env:USERPROFILE\micromamba\envs\r-terminal-app"

$env:R_HOME = "$envPath\Lib\R"

$env:PATH = @(
  "$envPath\Library\bin",
  "$envPath\Library\mingw-w64\bin",
  "$envPath\Lib\R\bin\x64",
  "$envPath\Lib\R\bin",
  "$envPath\Scripts",
  "$envPath"
) -join ";" + ";" + $env:PATH

& "$envPath\Lib\R\bin\x64\Rterm.exe" --vanilla --interactive
```

### Linux

```bash
ENV_DIR="$HOME/micromamba/envs/r-terminal-app"
export R_HOME="$ENV_DIR/lib/R"
export PATH="$ENV_DIR/bin:$PATH"
export LD_LIBRARY_PATH="$ENV_DIR/lib:${LD_LIBRARY_PATH:-}"
"$ENV_DIR/bin/R" --vanilla --interactive
```
