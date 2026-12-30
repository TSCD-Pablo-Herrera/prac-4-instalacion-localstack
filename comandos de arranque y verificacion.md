# Comandos de arranque y verificación del contenedor LocalStack

Entorno: Windows 11, Docker 29.6.1 sobre WSL2, AWS CLI 2.36.45, terminal Bash.

## Comprobación de herramientas

```bash
docker --version
aws --version
curl --version
```

## Imagen

```bash
docker pull localstack/localstack
docker images localstack/localstack
```

Resultado: `localstack/localstack:latest`, 1.62GB en disco, 349MB de contenido.

## Token

La imagen usada activa una licencia al arrancar. El token se carga sin mostrarlo en pantalla ni guardarlo en el historial:

```bash
read -rs LOCALSTACK_AUTH_TOKEN && export LOCALSTACK_AUTH_TOKEN
```

## Arranque

```bash
docker run --rm -it \
  --name localstack-p4 \
  -p 4566:4566 \
  -p 4510-4559:4510-4559 \
  -e LOCALSTACK_AUTH_TOKEN \
  localstack/localstack
```

`-e LOCALSTACK_AUTH_TOKEN` va sin valor: Docker lo toma del entorno. El arranque termina con el mensaje `Ready.` (LocalStack 2026.10.3).

## Verificación (en otra terminal)

```bash
docker ps --filter name=localstack-p4 --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
curl -s http://localhost:4566/_localstack/info
```

Resultado: contenedor `Up 2 minutes (healthy)`, puertos 4566 y 4510-4559 publicados; el endpoint responde con `"version": "2026.10.3:6ef462a3"` e `"is_license_activated": true`.

## Parada

```bash
docker stop localstack-p4
```

Con `--rm`, el contenedor y su estado se eliminan al detenerlo.

## Ciclo completo con un script

```bash
bash run_localstack_checks.sh
echo $?
```

Arranca `localstack/localstack:4.14.0` (no pidió token), espera a que responda, comprueba S3, EC2 y DynamoDB y detiene el contenedor. Resultado: cuatro comprobaciones correctas, `Fallos: 0` y código de salida 0.
