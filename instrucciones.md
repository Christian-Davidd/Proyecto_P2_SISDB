# Práctica de replicación con MySQL 8.4

El objetivo es registrar un producto en Quito, consultar su precio en Guayaquil y demostrar cómo la sucursal recupera una actualización pendiente. Al final se elimina el producto de prueba y se comprueba el resultado en ambas sedes.

## 1. Preparar el equipo

Cada compañero puede ejecutar el ejercicio completo en su propio equipo. Se necesita Docker con contenedores Linux y el complemento Docker Compose v2 reciente o superior. En Windows basta con iniciar Docker Desktop y abrir PowerShell. La primera ejecución necesita internet para descargar la imagen oficial `mysql:8.4`.

Clona o descarga el repositorio completo. Abre dos terminales en la carpeta que contiene `compose.yaml`. Los dos servidores y el cliente `mysql` se ejecutan dentro de Docker. Si tienes MySQL instalado en tu equipo, puedes dejarlo encendido. Los contenedores usan una red interna sin publicar puertos en el equipo.

En la primera terminal comprueba que Docker responde.

```sh
docker version
docker compose version
```

### Inicio automático con PowerShell

Ejecuta este comando desde la carpeta del proyecto. En una copia nueva, el script genera tres claves aleatorias, las guarda en `.env` junto a `compose.yaml` y levanta los dos contenedores. Si ya existe `.env`, usa las claves de ese archivo.

```powershell
.\iniciar.ps1
```

### Inicio manual con Docker Compose

Usa estos pasos si trabajas desde Bash o PowerShell bloquea el script.

1. Si la carpeta aún no tiene un archivo `.env`, créalo a partir de la plantilla con este comando de PowerShell.

   ```powershell
   Copy-Item -LiteralPath .env.example -Destination .env
   ```

   En Bash, usa `cp .env.example .env`.

2. Abre `.env` en un editor y completa las tres líneas vacías. Escribe una clave distinta de 16 a 32 letras y números después de cada signo `=`. Guarda el archivo con el nombre exacto `.env`.

3. Levanta los dos contenedores desde esa misma carpeta.

   ```sh
   docker compose up -d --wait --wait-timeout 120
   docker compose ps
   ```

Conserva el mismo `.env` mientras uses los volúmenes. MySQL guarda las contraseñas al inicializar los datos. Git ignora este archivo, así que cada compañero genera o configura sus propias claves en su copia.

Espera a que `quito` y `guayaquil` aparezcan como `healthy`. Compose inicia Quito primero y espera a que la tabla esté disponible. Después inicia Guayaquil, que obtiene la tabla y sus registros por replicación.

## 2. Abrir las dos sesiones

Abre el archivo local `.env` antes de compartir pantalla. En Windows puedes abrirlo con `notepad .env`. Cuando MySQL muestre `Enter password:`, pega solo el valor que aparece después del signo `=` en la línea correspondiente y pulsa Enter. La terminal mantiene la clave oculta mientras la ingresas.

| Sesión | Usuario | Línea del archivo `.env` |
| --- | --- | --- |
| Terminal 1 · Quito | `catalogo` | `CATALOGO_PASSWORD` |
| Terminal 2 · Guayaquil | `root` | `MYSQL_ROOT_PASSWORD` |
| Conexión entre las dos bases | `replicador` | `REPLICA_PASSWORD` (Docker Compose la pasa a los scripts de MySQL) |

**Terminal 1 · Quito.** Abre la sesión con el usuario `catalogo` para ejecutar el CRUD.

```sh
docker compose exec quito mysql --default-character-set=utf8mb4 -u catalogo -p supermercado
```

**Terminal 2 · Guayaquil.** Abre la sesión con `root` para consultar la réplica y poder pausarla durante la exposición. La opción `super_read_only` bloquea las escrituras directas sobre el catálogo, incluso para esta cuenta.

```sh
docker compose exec guayaquil mysql --default-character-set=utf8mb4 -u root -p supermercado
```

En adelante, ejecuta las consultas donde veas `mysql>`. En **Guayaquil** revisa el canal de replicación. Escribe la barra invertida y la G mayúscula al final.

```sql
SHOW REPLICA STATUS\G
```

| Campo | Valor esperado | Qué indica |
| --- | --- | --- |
| `Source_Host` | `quito` | Servidor de origen |
| `Replica_IO_Running` | `Yes` | La réplica está conectada y recibe eventos |
| `Replica_SQL_Running` | `Yes` | La réplica puede aplicar los eventos |
| `Auto_Position` | `1` | Usa los identificadores de transacciones para pedir los cambios pendientes |
| `Last_IO_Error` y `Last_SQL_Error` | Vacíos | Sin errores registrados en estos procesos |

## 3. Ejecutar el CRUD en vivo

Coloca las terminales una al lado de la otra. Cada comando `SOURCE` ejecuta un archivo SQL de la carpeta [practica](practica/) montada dentro del contenedor. Escríbelo en su propia línea y pulsa Enter. Si prefieres teclear SQL, usa las sentencias del archivo correspondiente en lugar de ejecutar el archivo.

**Punto de partida.** Ejecuta esta línea en **ambas sedes**. Verás el nombre del servidor, su identificador, el indicador de solo lectura y el catálogo inicial con arroz, jabón y leche.

```sql
SOURCE /practica/consultar.sql
```

### Crear y leer

En **Quito** registra el aceite vegetal de un litro con el código `ACE001`. El [INSERT](practica/crear.sql) asigna el precio de $2,50 y muestra el catálogo actualizado.

```sql
SOURCE /practica/crear.sql
```

En **Guayaquil** ejecuta el [SELECT](practica/consultar.sql). Espera a ver el aceite a $2,50 antes de seguir. La replicación es asíncrona, así que puedes repetir la consulta si el cambio todavía está en tránsito.

```sql
SOURCE /practica/consultar.sql
```

### Actualizar y mostrar el retraso

1. En **Guayaquil**, pausa el canal. La base permanece disponible para consultas.

   ```sql
   STOP REPLICA;
   ```

2. En **Quito**, aplica el [UPDATE](practica/actualizar.sql). El filtro `WHERE codigo = 'ACE001'` limita el cambio al aceite.

   ```sql
   SOURCE /practica/actualizar.sql
   ```

3. En **Guayaquil**, consulta otra vez. Muestra las dos pantallas al público. Quito tiene **$2,75** y Guayaquil conserva **$2,50**.

   ```sql
   SOURCE /practica/consultar.sql
   ```

4. En **Guayaquil**, reanuda el canal y comprueba que ambos procesos vuelven a mostrar `Yes`.

   ```sql
   START REPLICA;
   SHOW REPLICA STATUS\G
   ```

5. En **Guayaquil**, repite la consulta hasta ver **$2,75**. El único `UPDATE` se ejecutó en Quito.

   ```sql
   SOURCE /practica/consultar.sql
   ```

### Eliminar y comprobar

En **Quito**, ejecuta el [DELETE](practica/eliminar.sql) del producto de prueba.

```sql
SOURCE /practica/eliminar.sql
```

En **Guayaquil**, verifica que vuelves a ver los tres productos iniciales y que el código del aceite devuelve cero filas.

```sql
SOURCE /practica/consultar.sql
SELECT * FROM productos WHERE codigo = 'ACE001';
```

Puedes repetir el recorrido desde «Crear y leer». Si interrumpiste una demostración con el aceite registrado, reanuda el canal en Guayaquil y completa el paso de eliminación antes de empezar de nuevo.

## 4. Explicar cómo viaja un cambio

1. MySQL confirma la transacción en Quito y la registra en el **registro binario** (`binlog`). Cada transacción registrada tiene un identificador único, el **GTID**.
2. Guayaquil se conecta a `quito:3306` mediante el usuario `replicador` y una conexión cifrada con TLS. Con `SOURCE_AUTO_POSITION = 1` solicita las transacciones que le faltan.
3. El receptor guarda los eventos en un registro local llamado **relay log**. El proceso de aplicación reproduce los cambios de las tablas de `supermercado` en el volumen de Guayaquil.
4. El personal consulta esa copia local. Quito puede confirmar un precio antes de que Guayaquil lo aplique. Durante la pausa, una consulta en la sucursal puede devolver el precio anterior.

El laboratorio representa dos sedes en una sola computadora. Cada instancia tiene su propio almacenamiento. Si se apaga el equipo, ambas se detienen. La eliminación también se replica, por lo que para recuperar datos borrados haría falta un respaldo independiente.

## 5. Cerrar y volver a iniciar

Sal de cada sesión de MySQL con `exit`. Desde PowerShell o la terminal del sistema, detén el laboratorio conservando los volúmenes.

```sh
docker compose down
```

Para continuar otro día, repite el comando de inicio del paso 1 y abre las dos sesiones del paso 2. Los archivos de `mysql/` se ejecutan solo con volúmenes nuevos. Los archivos de `practica/` se leen cada vez que usas `SOURCE`.

## Si algo falla

- **Docker no responde.** Inicia Docker Desktop y espera a que `docker version` muestre las secciones de cliente y servidor.
- **Falta el archivo de configuración.** Ubícate en la carpeta de `compose.yaml` en ambas terminales.
- **Docker Compose pide completar `.env`.** Comprueba que el archivo se llame exactamente `.env`, que esté junto a `compose.yaml` y que las tres líneas tengan un valor.
- **MySQL devuelve `Access denied`.** Comprueba el usuario y la clave de esa terminal en la tabla del paso 2. Si cambiaste `.env` después del primer arranque, recupera las claves con las que inicializaste los volúmenes.
- **Una sede no llega a `healthy`.** Ejecuta `docker compose logs --tail 60 quito guayaquil` en la terminal del sistema. Comprueba que descargaste también las carpetas `mysql` y `practica`.
- **El precio sigue desactualizado.** Consulta `SHOW REPLICA STATUS\G` en Guayaquil. Si dejaste el canal en pausa, ejecuta `START REPLICA;`. Si hay un error, revisa `Last_IO_Error` y `Last_SQL_Error`.

**Reinicio completo opcional.** Úsalo únicamente si quieres borrar todos los datos del laboratorio y volver a ejecutar los scripts de inicialización. El parámetro `-v` elimina los dos volúmenes de este proyecto.

```sh
docker compose down -v
docker compose up -d --wait --wait-timeout 120
```

## Referencias para la exposición

- [Replicación en MySQL 8.4](https://dev.mysql.com/doc/refman/8.4/en/replication.html)
- [Posicionamiento automático con GTID](https://dev.mysql.com/doc/refman/8.4/en/replication-gtids-auto-positioning.html)
- [Campos de SHOW REPLICA STATUS](https://dev.mysql.com/doc/refman/8.4/en/show-replica-status.html)
- [Docker Compose](https://docs.docker.com/compose/)
