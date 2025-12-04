#!/bin/bash

# Archivo YAML con IPs
YAML_FILE="hosts.yaml"
PASSWORD="123456"
USER="user"

# Verificar yq
if ! command -v yq &> /dev/null; then
    echo "ERROR: yq no está instalado. Instálalo con:"
    echo "sudo apt install yq"
    exit 1
fi

# Extraer lista de IPs del YAML
IPS=$(yq '.ips[]' "$YAML_FILE")

# Recorrer las IPs
for ip in $IPS; do
    echo "Copiando clave a $ip..."

    /usr/bin/expect <<EOF
        spawn ssh-copy-id ${USER}@${ip}
        expect {
            "yes/no" { send "yes\r"; exp_continue }
            "password:" { send "$PASSWORD\r" }
        }
        expect eof
EOF

done
