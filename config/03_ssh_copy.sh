#!/bin/bash

YAML_FILE="hosts.yaml"
PASSWORD="123456"
USER="user"
ERROR_LOG="ssh_copy_errors.log"

# Limpia log anterior
> "$ERROR_LOG"

# Verificar yq
if ! command -v yq &> /dev/null; then
    echo "ERROR: yq no está instalado. Instálalo con:"
    echo "sudo apt install yq"
    exit 1
fi

# Verificar expect
if ! command -v expect &> /dev/null; then
    echo "ERROR: expect no está instalado. Instálalo con:"
    echo "sudo apt install expect"
    exit 1
fi

EXPECT_BIN=$(which expect)

# Extraer IPs del YAML
IPS=$(yq -r '.ips[]' "$YAML_FILE")

# Función para intentar copiar la clave
copy_ssh_key() {
    local IP=$1

    $EXPECT_BIN <<EOF
        spawn ssh-copy-id ${USER}@${IP}
        set timeout 10
        expect {
            "already exist" { exit 0 }
            "yes/no" { send "yes\r"; exp_continue }
            "password:" { send "$PASSWORD\r" }
            timeout { exit 1 }
        }
        expect eof
EOF

    return $?
}

# Recorre IP por IP
for ip in $IPS; do
    echo "→ Copiando clave a $ip..."

    # PRIMER INTENTO
    copy_ssh_key "$ip"
    RESULT=$?

    if [ $RESULT -eq 0 ]; then
        echo "   ✔ Clave copiada correctamente o ya existente"
        continue
    fi

    echo "   ❗ Falló primer intento, reintentando..."

    # SEGUNDO INTENTO
    copy_ssh_key "$ip"
    RESULT=$?

    if [ $RESULT -eq 0 ]; then
        echo "   ✔ Clave copiada correctamente en el segundo intento"
        continue
    fi

    echo "   ✘ Error final con $ip, guardando en log"
    echo "$ip - Error al copiar clave SSH" >> "$ERROR_LOG"
done

# Mostrar errores al final
echo
echo "========================================"
echo "   RESUMEN"
echo "========================================"

if [ -s "$ERROR_LOG" ]; then
    echo "❌ Errores encontrados en:"
    cat "$ERROR_LOG"
else
    echo "✔ Todas las máquinas procesadas correctamente"
fi

echo "========================================"
