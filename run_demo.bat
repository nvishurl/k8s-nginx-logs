@echo off
if not "%~1"=="go" (
  start "" conhost.exe cmd.exe /c call "%~f0" go
  exit /b 0
)
chcp 65001 >nul
title k8s-nginx-logs
mode con cols=130 lines=48
cd /d "%~dp0"
set "TOOLS=%LOCALAPPDATA%\k8s-tools"
set "PATH=%PATH%;%LOCALAPPDATA%\k8s-tools;C:\Program Files\Kubernetes\Minikube;C:\Program Files\Docker\Docker\resources\bin"
set MINIKUBE_IN_STYLE=false
set "SHOT=powershell -NoProfile -ExecutionPolicy Bypass -File shot.ps1 -Out"
prompt k8s-nginx-logs$G$S
if not exist screenshots mkdir screenshots

echo This script will:
echo  - download Minikube and kubectl to %TOOLS% if they are missing
echo  - start Docker Desktop if it is not running
echo  - run the lab and save 6 screenshots to the "screenshots" folder
echo Do not cover this window while it works. Close it now to cancel.
pause

if not exist "%TOOLS%" mkdir "%TOOLS%"
where minikube >nul 2>&1
if not errorlevel 1 goto have_minikube
call :fetch minikube.exe https://github.com/kubernetes/minikube/releases/latest/download/minikube-windows-amd64.exe
if errorlevel 1 goto fail
:have_minikube
where kubectl >nul 2>&1
if not errorlevel 1 goto have_kubectl
set KVER=
for /f %%v in ('curl.exe -sL https://dl.k8s.io/release/stable.txt') do set "KVER=%%v"
if not defined KVER goto fail
call :fetch kubectl.exe https://dl.k8s.io/release/%KVER%/bin/windows/amd64/kubectl.exe
if errorlevel 1 goto fail
:have_kubectl

docker info >nul 2>&1
if not errorlevel 1 goto ready
echo Starting Docker Desktop...
start "" "C:\Program Files\Docker\Docker\Docker Desktop.exe"
set N=0
:wait_docker
ping -n 6 127.0.0.1 >nul
docker info >nul 2>&1
if not errorlevel 1 goto ready
set /a N+=1
if %N% lss 60 goto wait_docker
goto fail

:ready
cls
@echo on

minikube version
kubectl version --client
@%SHOT% screenshots\1.png
@if errorlevel 1 pause
@cls

minikube start --driver=docker
@if errorlevel 1 goto fail
kubectl wait --for=condition=Ready node/minikube --timeout=120s
kubectl get nodes
@%SHOT% screenshots\2.png
@if errorlevel 1 pause
@cls

kubectl apply -f deployment.yaml -f service.yaml
@if errorlevel 1 goto fail
kubectl rollout status deployment/myapp --timeout=300s
@if errorlevel 1 goto fail
kubectl get deployments
kubectl get pods
kubectl get services
@for /f "tokens=2 delims=/" %%i in ('kubectl get pods -o name') do @set POD=%%i
@%SHOT% screenshots\3.png
@if errorlevel 1 pause
@cls

kubectl logs %POD%
@if errorlevel 1 goto fail
@%SHOT% screenshots\4.png
@if errorlevel 1 pause
@cls

@echo off
if exist "%TEMP%\k8s-url.txt" del "%TEMP%\k8s-url.txt"
start "k8s-tunnel" /min cmd /c "minikube service myapp --url > "%TEMP%\k8s-url.txt""
set N=0
set URL=
:wait_url
ping -n 3 127.0.0.1 >nul
for /f "usebackq delims=" %%u in (`findstr /b "http" "%TEMP%\k8s-url.txt"`) do set "URL=%%u"
if defined URL goto got_url
set /a N+=1
if %N% lss 30 goto wait_url
goto fail
:got_url
echo Opening %URL%
%SHOT% screenshots\5.png -Url %URL%
if not errorlevel 1 goto page_done
start "" %URL%
echo Take a screenshot of the nginx page in the browser and save it as screenshots\5.png
pause
:page_done
cls
@echo on

kubectl exec %POD% -- curl -s http://127.0.0.1/missing
kubectl logs %POD% --tail=6
@%SHOT% screenshots\6.png
@if errorlevel 1 pause
@kubectl logs %POD% > screenshots\pod-logs.txt 2>&1
@cls

@taskkill /fi "WINDOWTITLE eq k8s-tunnel*" /t /f >nul 2>&1
minikube stop
@echo.
@echo Done. Screenshots are in the "screenshots" folder.
@pause
@exit /b 0

:fail
@echo off
echo.
echo Something went wrong, see the messages above. Take a screenshot of this window.
pause
exit /b 1

:fetch
echo Downloading %1 ...
curl.exe -L --fail -o "%TOOLS%\%1.part" %2
if errorlevel 1 exit /b 1
curl.exe -sL --fail -o "%TOOLS%\%1.sha256" %2.sha256
if errorlevel 1 exit /b 1
set SUM=
for /f "usebackq" %%h in ("%TOOLS%\%1.sha256") do set "SUM=%%h"
if not defined SUM exit /b 1
certutil -hashfile "%TOOLS%\%1.part" SHA256 | findstr /i "%SUM%" >nul
if errorlevel 1 (
  echo Checksum of %1 does not match, the file was not installed.
  del "%TOOLS%\%1.part"
  exit /b 1
)
move /y "%TOOLS%\%1.part" "%TOOLS%\%1" >nul
exit /b 0
