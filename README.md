# Replicación de precios en una cadena de supermercados

La oficina central de Quito administra los precios de 12 sucursales. Cuando el catálogo viaja en hojas de cálculo, cada local depende de que alguien importe la última versión. En este laboratorio, Guayaquil representa a una sucursal que consulta su propia copia del catálogo.

MySQL 8.4 replica los cambios de Quito a Guayaquil de forma asíncrona. Con dos terminales se puede ver cómo un mismo producto tiene dos precios durante una pausa y cómo la sucursal recupera el cambio al reanudar la replicación.

```mermaid
flowchart LR
    A["Administración<br/>CRUD"] --> Q[("Quito · MySQL 1<br/>Catálogo central")]
    Q -->|"Cambios del binlog por TLS"| G[("Guayaquil · MySQL 2<br/>Réplica de solo lectura")]
    B["Personal de sucursal<br/>SELECT"] --> G
```

## Inicio rápido

Con Docker en ejecución, abre PowerShell en la raíz del repositorio. El siguiente comando genera las claves locales la primera vez y levanta ambas sedes.

```powershell
.\iniciar.ps1
```

Sigue las [instrucciones del ejercicio](instrucciones.md) para iniciar desde otra terminal, abrir las sesiones de MySQL, ejecutar el CRUD y comprobar la réplica.

| Archivo | Función |
| --- | --- |
| [compose.yaml](compose.yaml) | Define las dos instancias, la red interna y un volumen por sede. |
| [01-catalogo.sql](mysql/quito/01-catalogo.sql) | Crea la base, la tabla y tres productos de ejemplo en Quito. |
| [02-usuarios.sh](mysql/quito/02-usuarios.sh) | Ejecuta el SQL que asigna permisos al encargado del catálogo y al usuario de replicación. |
| [01-replica.sh](mysql/guayaquil/01-replica.sh) | Configura el origen de los cambios y la protección de solo lectura. |
| [practica/](practica/) | Contiene las cuatro consultas del CRUD para ejecutar en clase. |
