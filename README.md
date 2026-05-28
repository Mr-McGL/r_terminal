# R Terminal App

Aplicación de terminal autocontenida para Windows que abre una consola interactiva de R.

El paquete final incluye el runtime de R y sus dependencias dentro de una carpeta `env`. Así como un script `run_r_console.bat` que configura el entorno y lanza la consola de R.

## Requisitos en la máquina de construcción

La máquina donde se crea el paquete necesita:

- Windows
- Micromamba instalado

## Archivos del proyecto

```text
r_terminal/
  environment.yml
  create_env.ps1
  build_package.ps1
  run_r_console.bat
  README.md
```

## Creación del entorno y el fichero comprimido

```ps
.\create_env.ps1
```

## Uso manual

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

## Uso con el script `run_r_console.bat`

```ps
run_r_console.bat
```

## Creación del paquete final

```ps
.\build_package.ps1
```

Después empaquetará el entorno r-terminal-app y generará:

```ps
dist\r-terminal-app.zip
```

## Desinsatalar el entorno

```ps
micromamba env remove -n r-terminal-app -y; Remove-Item -Recurse -Force "$env:USERPROFILE\micromamba\envs\r-terminal-app" -ErrorAction SilentlyContinue
micromamba env remove -n pack-tools -y; Remove-Item -Recurse -Force "$env:USERPROFILE\micromamba\envs\pack-tools" -ErrorAction SilentlyContinue
```
