# Pruebas documentadas sobre servicios simulados

Servicios probados: EC2 y DynamoDB, contra LocalStack en `http://localhost:4566`.

## EC2

### Crear una instancia simulada

```bash
aws ec2 run-instances \
  --image-id ami-12345678 \
  --count 1 \
  --instance-type t2.micro \
  --profile default \
  --region us-east-1 \
  --endpoint-url http://localhost:4566 \
  --no-cli-pager
```

Resultado: JSON con una reserva, `"OwnerId": "000000000000"` y una instancia con su volumen y su interfaz de red. Para repetirla es preferible `--profile localstack`, que solo tiene claves ficticias.

### Crear y listar con Boto3

```bash
uv run python prof_r1.py
```

```text
Instancia EC2 simulada creada correctamente
ID: i-d238a6b48849342cc
Imagen: ami-12345678
Tipo: t2.micro
Estado: pending

Instancias EC2 existentes en LocalStack:
----------------------------------------
ID: i-d238a6b48849342cc
Imagen: ami-12345678
Tipo: t2.micro
Estado: running
```

### Comprobaciones automáticas en Bash

```bash
INSTANCE_ID=$(aws ec2 run-instances \
  --image-id ami-12345678 \
  --count 1 \
  --instance-type t2.micro \
  --region us-east-1 \
  --endpoint-url http://localhost:4566 \
  --query 'Instances[0].InstanceId' \
  --output text)

if [[ "$INSTANCE_ID" == i-* ]]; then
  echo "Prueba superada: se obtuvo el identificador $INSTANCE_ID"
else
  echo "Prueba fallida: no se obtuvo un identificador de instancia"
  exit 1
fi

INSTANCE_TYPE=$(aws ec2 describe-instances \
  --instance-ids "$INSTANCE_ID" \
  --region us-east-1 \
  --endpoint-url http://localhost:4566 \
  --query 'Reservations[0].Instances[0].InstanceType' \
  --output text \
  --no-cli-pager)

if [[ "$INSTANCE_TYPE" == "t2.micro" ]]; then
  echo "Prueba superada: el tipo de instancia es t2.micro"
else
  echo "Prueba fallida: el tipo obtenido es $INSTANCE_TYPE"
  exit 1
fi
```

```text
Prueba superada: se obtuvo el identificador i-f953a65a283095b04
Prueba superada: el tipo de instancia es t2.micro
```

## DynamoDB

### Crear la tabla

```bash
aws dynamodb create-table \
  --table-name MiTabla \
  --attribute-definitions AttributeName=Id,AttributeType=S \
  --key-schema AttributeName=Id,KeyType=HASH \
  --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 \
  --endpoint-url=http://localhost:4566
```

Resultado: `"TableStatus": "CREATING"`; después, `describe-table` devuelve `ACTIVE`.

### Insertar tres ítems y contarlos

```bash
aws dynamodb put-item --table-name MiTabla --item '{"Id":{"S":"1"},"Nombre":{"S":"Alice"}}' --region us-east-1 --endpoint-url http://localhost:4566
aws dynamodb put-item --table-name MiTabla --item '{"Id":{"S":"2"},"Nombre":{"S":"Bruno"}}' --region us-east-1 --endpoint-url http://localhost:4566
aws dynamodb put-item --table-name MiTabla --item '{"Id":{"S":"3"},"Nombre":{"S":"Carla"}}' --region us-east-1 --endpoint-url http://localhost:4566
aws dynamodb scan --table-name MiTabla --select COUNT --region us-east-1 --endpoint-url http://localhost:4566
```

```json
{
    "Count": 3,
    "ScannedCount": 3,
    "ConsumedCapacity": null
}
```

### Consultar un ítem

```bash
aws dynamodb get-item \
  --table-name MiTabla \
  --key '{"Id":{"S":"2"}}' \
  --consistent-read \
  --region us-east-1 \
  --endpoint-url http://localhost:4566
```

```json
{
    "Item": {
        "Id": {
            "S": "2"
        },
        "Nombre": {
            "S": "Bruno"
        }
    }
}
```

## Limpieza

```bash
aws dynamodb delete-table --table-name MiTabla --region us-east-1 --endpoint-url http://localhost:4566
aws dynamodb list-tables --region us-east-1 --endpoint-url http://localhost:4566 --no-cli-pager
aws ec2 terminate-instances --instance-ids "$INSTANCE_ID" --region us-east-1 --endpoint-url http://localhost:4566 --no-cli-pager
docker stop localstack-p4
```

Resultado: `"TableNames": []`, instancia `i-f953a65a283095b04` en `terminated` y contenedor detenido.
