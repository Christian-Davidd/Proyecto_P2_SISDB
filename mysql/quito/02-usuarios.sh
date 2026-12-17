#!/bin/bash
# MySQL ejecuta este archivo al crear el volumen de Quito.
if [[ ! $REPLICA_PASSWORD =~ ^[a-zA-Z0-9_]{1,32}$ || ! $CATALOGO_PASSWORD =~ ^[a-zA-Z0-9_]{1,32}$ ]]; then
    echo 'Revisa el formato de las claves en .env.example.' >&2
    exit 1
fi

MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql --protocol=socket -u root <<SQL
SET SESSION sql_log_bin = 0;

CREATE USER 'replicador'@'%' IDENTIFIED BY '$REPLICA_PASSWORD' REQUIRE SSL;
GRANT REPLICATION SLAVE ON *.* TO 'replicador'@'%';

CREATE USER 'catalogo'@'localhost' IDENTIFIED BY '$CATALOGO_PASSWORD';
GRANT SELECT, INSERT, UPDATE, DELETE ON supermercado.productos TO 'catalogo'@'localhost';
SQL
