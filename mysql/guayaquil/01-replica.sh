#!/bin/bash
if [[ ! $REPLICA_PASSWORD =~ ^[a-zA-Z0-9_]{1,32}$ ]]; then
    echo 'Revisa el formato de REPLICA_PASSWORD en .env.example.' >&2
    exit 1
fi

MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql --protocol=socket -u root <<SQL
-- El servidor definitivo inicia el canal al arrancar después de la inicialización.
CHANGE REPLICATION SOURCE TO
    SOURCE_HOST = 'quito',
    SOURCE_PORT = 3306,
    SOURCE_USER = 'replicador',
    SOURCE_PASSWORD = '$REPLICA_PASSWORD',
    SOURCE_SSL = 1,
    SOURCE_AUTO_POSITION = 1,
    SOURCE_CONNECT_RETRY = 3;

-- Activar solo lectura desde el siguiente arranque, incluida la cuenta root.
SET PERSIST_ONLY super_read_only = ON;
SQL
