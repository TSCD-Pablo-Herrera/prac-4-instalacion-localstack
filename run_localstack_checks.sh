#!/usr/bin/env bash
# Levanta LocalStack, espera a que este disponible, ejecuta una bateria minima
# de comprobaciones y detiene el contenedor. Devuelve 0 solo si todas pasan.
# La version 4.14.0 no exige token. Con otra imagen que lo pida (LOCALSTACK_IMAGE),
# se toma LOCALSTACK_AUTH_TOKEN del entorno, si existe.
set -uo pipefail

CONTENEDOR="localstack-p4"
ENDPOINT="http://localhost:4566"
ESPERA_MAX=120
IMAGEN="${LOCALSTACK_IMAGE:-localstack/localstack:4.14.0}"

# Credenciales ficticias: ninguna llamada usa las del equipo.
export AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_SESSION_TOKEN=test
export AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
unset AWS_PROFILE

local_aws() { aws --endpoint-url "$ENDPOINT" "$@"; }

docker run -d --rm --name "$CONTENEDOR" \
  -p 4566:4566 -p 4510-4559:4510-4559 \
  -e LOCALSTACK_AUTH_TOKEN \
  "$IMAGEN" > /dev/null || { echo "ERROR: no se pudo arrancar"; exit 1; }
trap 'docker stop "$CONTENEDOR" > /dev/null; echo "Contenedor detenido"' EXIT

echo "Esperando a LocalStack..."
inicio=$SECONDS
until curl -sf "$ENDPOINT/_localstack/health" > /dev/null; do
  if (( SECONDS - inicio >= ESPERA_MAX )); then
    echo "ERROR: LocalStack no respondio en ${ESPERA_MAX}s"; exit 1
  fi
  sleep 2
done
echo "LocalStack disponible en $((SECONDS - inicio)) s"

fallos=0
comprobar() { # comprobar "descripcion" "patron esperado" "valor obtenido"
  if [[ "$3" == $2 ]]; then echo "OK    $1: $3"
  else echo "FALLO $1: se obtuvo '$3'"; fallos=$((fallos + 1)); fi
}

local_aws s3 mb s3://prueba-p4 > /dev/null
comprobar "S3 bucket listado" "*prueba-p4*" "$(local_aws s3 ls)"

ID=$(local_aws ec2 run-instances --image-id ami-12345678 --count 1 \
  --instance-type t2.micro --query 'Instances[0].InstanceId' --output text)
comprobar "EC2 identificador" "i-*" "$ID"
comprobar "EC2 tipo" "t2.micro" "$(local_aws ec2 describe-instances --instance-ids "$ID" \
  --query 'Reservations[0].Instances[0].InstanceType' --output text)"

local_aws dynamodb create-table --table-name PruebaP4 \
  --attribute-definitions AttributeName=Id,AttributeType=S \
  --key-schema AttributeName=Id,KeyType=HASH \
  --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 > /dev/null
local_aws dynamodb wait table-exists --table-name PruebaP4
local_aws dynamodb put-item --table-name PruebaP4 \
  --item '{"Id":{"S":"1"},"Nombre":{"S":"Alice"}}'
comprobar "DynamoDB lectura" "Alice" "$(local_aws dynamodb get-item --table-name PruebaP4 \
  --key '{"Id":{"S":"1"}}' --query 'Item.Nombre.S' --output text)"

echo "Fallos: $fallos"
(( fallos == 0 ))
