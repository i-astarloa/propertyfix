@echo off
REM Arranque de PropertyFix en Windows: doble clic en este archivo.
REM Deja esta ventana abierta mientras uses la web: cerrarla apaga PropertyFix.
cd /d "%~dp0"
chcp 65001 >nul

if not exist ".venv\Scripts\python.exe" (
  where python >nul 2>nul
  if errorlevel 1 (
    echo [!] No se encuentra Python. Instala Python 3.12 desde https://www.python.org/downloads/ marcando "Add python.exe to PATH".
    pause & exit /b 1
  )
  echo Creando el entorno virtual e instalando dependencias ^(solo la primera vez, 1-2 minutos^)...
  python -m venv .venv || (pause & exit /b 1)
  ".venv\Scripts\python.exe" -m pip install --quiet --upgrade pip
  ".venv\Scripts\python.exe" -m pip install --quiet -r requirements.txt || (pause & exit /b 1)
)

REM --- Ollama (modelo de IA local): localizarlo, encenderlo si está apagado y descargar el modelo ---
set "OLLAMA="
where ollama >nul 2>nul && set "OLLAMA=ollama"
if not defined OLLAMA if exist "%LOCALAPPDATA%\Programs\Ollama\ollama.exe" set "OLLAMA=%LOCALAPPDATA%\Programs\Ollama\ollama.exe"
if not defined OLLAMA (
  echo [!] Ollama no esta instalado. La app arrancara, pero los agentes usaran reglas de respaldo.
  echo     Instalalo desde https://ollama.com/download y vuelve a ejecutar este archivo.
  goto arrancar
)

curl -s -o nul http://localhost:11434/api/tags
if errorlevel 1 (
  echo Encendiendo Ollama...
  if exist "%LOCALAPPDATA%\Programs\Ollama\ollama app.exe" (
    start "" "%LOCALAPPDATA%\Programs\Ollama\ollama app.exe"
  ) else (
    start "Ollama" /min "%OLLAMA%" serve
  )
  for /l %%i in (1,1,30) do (
    curl -s -o nul http://localhost:11434/api/tags && goto ollama_ok
    timeout /t 1 /nobreak >nul
  )
  echo [!] Ollama no ha respondido en 30 s. La app arrancara con reglas de respaldo.
  goto arrancar
)
:ollama_ok
"%OLLAMA%" list | findstr /C:"qwen2.5:3b" >nul || (echo Descargando el modelo qwen2.5:3b ^(1,9 GB, solo la primera vez^)... & "%OLLAMA%" pull qwen2.5:3b)

:arrancar
".venv\Scripts\python.exe" -m propertyfix
pause
