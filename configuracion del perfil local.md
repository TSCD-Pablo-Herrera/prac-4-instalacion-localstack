# Configuración del perfil local (sin credenciales reales)

Se usa un perfil propio, `localstack`, separado de `default`. Las claves son el literal ficticio `test`.

## `~/.aws/config`

```ini
[profile localstack]
region = us-east-1
output = json
s3 =
    endpoint_url = http://localhost:4566
```

## `~/.aws/credentials`

```ini
[localstack]
aws_access_key_id = test
aws_secret_access_key = test
aws_session_token = test
```

## Comprobación

```bash
aws configure list --profile localstack
echo "Formato de salida: $(aws configure get output --profile localstack)"
echo "Endpoint de S3: $(aws configure get s3.endpoint_url --profile localstack)"
```

```text
NAME       : VALUE                    : TYPE             : LOCATION
profile    : localstack               : manual           : --profile
access_key : ****************test     : shared-credentials-file :
secret_key : ****************test     : shared-credentials-file :
region     : us-east-1                : config-file      : ~/.aws/config
Formato de salida: json
Endpoint de S3: http://localhost:4566
```

## Precaución

Que el valor esté guardado no implica que redirija las peticiones. El SDK de AWS solo busca `endpoint_url` en variables de entorno, a nivel de perfil o en una sección `services`; no dentro de `s3 =`. Por eso todas las pruebas válidas llevan `--endpoint-url http://localhost:4566` explícito. Alternativa (no usada en la práctica):

```ini
[profile localstack]
region = us-east-1
output = json
endpoint_url = http://localhost:4566
```
