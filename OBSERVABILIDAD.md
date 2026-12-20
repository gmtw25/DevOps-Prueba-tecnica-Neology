# Observabilidad

Nginx registra cada solicitud en JSON con un identificador, método, ruta, estado y tiempos de respuesta. Genera `X-Request-ID`, lo devuelve al cliente y lo envía al backend. Spring Boot todavía no incorpora ese identificador en sus logs, por lo que la correlación en el backend requiere instrumentación adicional.

Los logs de ECS llegan al grupo `/ecs/<project_name>`, con prefijos `frontend` y `backend`. El grupo conserva eventos durante siete días. Nginx registra la ruta sin parámetros de consulta.

## SLI y SLO propuestos

El SLI es el porcentaje de solicitudes a `/neo/` que Nginx responde con un código inferior a 500. El SLO inicial es 99.9 % en una ventana móvil de 30 días. Los errores 4xx se incluyen en el denominador y se consideran exitosos para este indicador. Los errores originados antes de llegar a Nginx no se contabilizan. Sin solicitudes, el indicador no se calcula.

Para medir los 30 días completos es necesario aumentar la retención del grupo de logs al menos a 30 días. Con la retención actual, la consulta solo cubre los datos disponibles de los últimos siete días. En CloudWatch Logs Insights, selecciona el grupo de ECS, el rango de 30 días y ejecuta:

```sql
fields @logStream, path, status
| filter @logStream like /frontend/ and path like /^\/neo\//
| stats count(*) as solicitudes, sum(if(status >= 500, 1, 0)) as errores_5xx
| filter solicitudes > 0
| fields solicitudes, errores_5xx, 100.0 * (solicitudes - errores_5xx) / solicitudes as disponibilidad_pct
```

Para investigar una petición, sustituye el identificador por el valor recibido en `X-Request-ID`:

```sql
fields @timestamp, request_id, method, path, status, request_time, upstream_response_time
| filter request_id = "IDENTIFICADOR"
| sort @timestamp desc
```

## Alarmas

Terraform crea un tema SNS y alarmas con umbrales iniciales que deben ajustarse al tráfico y a la capacidad real:

| Señal | Condición |
| --- | --- |
| Errores 5xx generados por el ALB o sus targets | Al menos 5 en 5 minutos, por separado |
| Latencia p95 del target | Mayor a 2 segundos durante dos periodos de 5 minutos |
| CPU o memoria de cada servicio ECS | Promedio mayor a 80 % durante dos periodos de 5 minutos |
| Conexiones a RDS | Promedio mayor a 50 durante dos periodos de 5 minutos |

Los datos ausentes se tratan como no infractores. Las métricas del ALB abarcan todo el tráfico y sus health checks, mientras el SLI filtra `/neo/`. La latencia del target es el tiempo hasta que el frontend comienza a responder, no una medición exclusiva del backend. La alarma de conexiones es un umbral absoluto, no un porcentaje del límite de PostgreSQL.

El output `alerts_topic_arn` identifica el tema. En la consola SNS, crea una suscripción de correo al tema y confirma el enlace recibido. Hasta confirmar una suscripción, las alarmas no enviarán correos.

Para verificar localmente, envía una petición a `/neo/` mediante el puerto del frontend y compara el encabezado `X-Request-ID` de la respuesta con el campo `request_id` en los logs del contenedor frontend. La entrega de eventos a CloudWatch y las notificaciones SNS requieren validación en AWS.
