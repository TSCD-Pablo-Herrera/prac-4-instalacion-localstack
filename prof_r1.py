import boto3
from botocore.exceptions import BotoCoreError, ClientError

ENDPOINT = "http://localhost:4566"
REGION = "us-east-1"

ec2 = boto3.client(
    "ec2",
    endpoint_url=ENDPOINT,
    region_name=REGION,
    aws_access_key_id="test",
    aws_secret_access_key="test",
    aws_session_token="test",
)


def crear_instancia():
    respuesta = ec2.run_instances(
        ImageId="ami-12345678",
        MinCount=1,
        MaxCount=1,
        InstanceType="t2.micro",
    )

    instancia = respuesta["Instances"][0]

    print("Instancia EC2 simulada creada correctamente")
    print(f"ID: {instancia['InstanceId']}")
    print(f"Imagen: {instancia['ImageId']}")
    print(f"Tipo: {instancia['InstanceType']}")
    print(f"Estado: {instancia['State']['Name']}")

    return instancia["InstanceId"]


def listar_instancias():
    respuesta = ec2.describe_instances()

    print("\nInstancias EC2 existentes en LocalStack:")

    encontradas = False

    for reserva in respuesta.get("Reservations", []):
        for instancia in reserva.get("Instances", []):
            encontradas = True

            print("----------------------------------------")
            print(f"ID: {instancia['InstanceId']}")
            print(f"Imagen: {instancia['ImageId']}")
            print(f"Tipo: {instancia['InstanceType']}")
            print(f"Estado: {instancia['State']['Name']}")

    if not encontradas:
        print("No hay instancias creadas.")


def main():
    try:
        crear_instancia()
        listar_instancias()
    except (BotoCoreError, ClientError) as error:
        print(f"Error al comunicarse con LocalStack: {error}")


if __name__ == "__main__":
    main()
