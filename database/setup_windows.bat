@echo off
setlocal

REM SmartParcel - Initialisation de la base PostgreSQL sous Windows
REM Lancer ce fichier depuis l'Explorateur Windows ou un terminal.
REM Ce script cree une nouvelle base : il ne supprime aucune base existante.

set "DB_NAME=smartparcel"

where createdb >nul 2>nul
if errorlevel 1 (
  echo ERREUR : createdb est introuvable.
  echo Installe PostgreSQL et ajoute son dossier bin au PATH Windows.
  echo Exemple : C:\Program Files\PostgreSQL\16\bin
  pause
  exit /b 1
)

where psql >nul 2>nul
if errorlevel 1 (
  echo ERREUR : psql est introuvable. Verifie le PATH PostgreSQL.
  pause
  exit /b 1
)

echo.
echo [1/2] Creation de la base %DB_NAME%...
createdb -U postgres "%DB_NAME%"
if errorlevel 1 (
  echo.
  echo La base n'a pas ete creee.
  echo Si elle existe deja, ne relance pas ce script dessus.
  echo Si PostgreSQL demande un mot de passe, saisis celui du compte postgres.
  pause
  exit /b 1
)

echo.
echo [2/2] Application du schema SQL...
psql -v ON_ERROR_STOP=1 -U postgres -d "%DB_NAME%" -f "%~dp0schema.sql"
if errorlevel 1 (
  echo.
  echo ERREUR pendant l'execution du schema.
  echo Consulte le message PostgreSQL ci-dessus.
  pause
  exit /b 1
)

echo.
echo SUCCES : la base %DB_NAME% a ete initialisee.
echo Tu peux maintenant configurer DATABASE_URL dans le backend.
pause
endlocal
