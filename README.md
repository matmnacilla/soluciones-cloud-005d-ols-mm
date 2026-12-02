# Examen Transversal – Soluciones Cloud (CCY0010, sección 005D_OLS)

**Estudiante:** Matías Ignacio Mancilla Olivares · **Iniciales:** MM
**Proyecto:** Sitio web sobre una arquitectura de 3 capas en AWS (AWS Academy Learner Lab, región us-east-1)

**URL del sitio (ALB):** http://ALB-MM-662684119.us-east-1.elb.amazonaws.com
*(Funciona solo mientras el Learner Lab está iniciado.)*

![Diagrama de arquitectura](diagrama.png)

## Arquitectura

| Capa | Servicio | Recurso |
|---|---|---|
| Red | VPC 10.0.0.0/16 en 2 AZ, 2 subredes públicas, 2 privadas, Internet Gateway | MM-vpc, MM-igw |
| Presentación | Application Load Balancer (HTTP:80) + Target Group | ALB-MM, TG-MM |
| Aplicación | Auto Scaling Group (mín 2 / máx 4, CPU 50 %) con EC2 t3.micro, Amazon Linux 2023, Apache + PHP | ASG-MM, LT-WEB-MM, EC2-WEB-MM |
| Datos | Amazon RDS MySQL 8.4 Multi-AZ en subredes privadas, backups de 7 días | rds-mm, dbsubnet-mm |
| Almacenamiento | Bucket S3 con versionado para recursos estáticos | s3-mm-eft-590184 |
| Seguridad | Security Groups encadenados (menor privilegio) | SG-ALB-MM → SG-WEB-MM → SG-RDS-MM |

## Archivos

- `user-data.sh`: script de inicio de la plantilla LT-WEB-MM. Instala Apache y PHP, sube el logo y el CSS al bucket S3 y genera `index.php`. La página muestra la instancia y la AZ que responden, y comprueba la conexión a RDS por el puerto 3306.
- `diagrama.png`: diagrama de la arquitectura implementada.

## Flujo de tráfico

Usuario → Internet Gateway → ALB-MM (SG-ALB-MM: 80 desde Internet) → instancias EC2 en us-east-1a / us-east-1b (SG-WEB-MM: 80 solo desde el ALB) → RDS Multi-AZ (SG-RDS-MM: 3306 solo desde la capa web). El navegador carga los recursos estáticos desde S3.
