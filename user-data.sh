#!/bin/bash
# User Data - LT-WEB-MM (EFT CCY0010 - Matias Mancilla, MM)
# Instala Apache + PHP y publica el sitio web de la capa de aplicacion.
dnf update -y
dnf install -y httpd php
systemctl enable --now httpd

BUCKET="s3-mm-eft-590184"
RDS_ENDPOINT="rds-mm.cni48oiaan40.us-east-1.rds.amazonaws.com"

# Metadatos de la instancia (IMDSv2)
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
MD="http://169.254.169.254/latest/meta-data"
ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" $MD/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" $MD/placement/availability-zone)
IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" $MD/local-ipv4)

# Recursos estaticos -> bucket S3 (prefijo static/), usando el rol LabInstanceProfile
mkdir -p /tmp/static
cat > /tmp/static/logo.svg <<'EOT'
<svg xmlns="http://www.w3.org/2000/svg" width="220" height="120" viewBox="0 0 220 120">
  <rect width="220" height="120" rx="14" fill="#1F3864"/>
  <path d="M60 78 a22 22 0 0 1 4-43 a28 28 0 0 1 52-6 a20 20 0 0 1 36 14 a17 17 0 0 1-2 35z" fill="#FFFFFF"/>
  <text x="110" y="108" font-family="Arial" font-size="16" font-weight="bold" fill="#FFB000" text-anchor="middle">MM - AWS 3 capas</text>
</svg>
EOT
cat > /tmp/static/style.css <<'EOT'
body{font-family:Arial,Helvetica,sans-serif;background:#f4f6fa;margin:0;color:#1d2433}
header{background:#1F3864;color:#fff;padding:24px 40px}
header h1{margin:0;font-size:26px}
main{max-width:860px;margin:30px auto;background:#fff;border-radius:12px;padding:30px 40px;box-shadow:0 2px 10px rgba(0,0,0,.08)}
table{border-collapse:collapse;width:100%;margin-top:14px}
td{padding:10px;border-bottom:1px solid #e3e7ee}
td:first-child{font-weight:bold;width:40%}
.ok{color:#0a7d32;font-weight:bold}.err{color:#b3261e;font-weight:bold}
footer{text-align:center;color:#6b7280;font-size:13px;padding:20px}
EOT
aws s3 cp /tmp/static/ s3://$BUCKET/static/ --recursive --region us-east-1

# Pagina principal
cat > /var/www/html/index.php <<EOT
<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><title>EFT CCY0010 - MM</title>
<link rel="stylesheet" href="https://$BUCKET.s3.amazonaws.com/static/style.css"></head>
<body>
<header><h1>Sitio web en arquitectura de 3 capas - AWS</h1>
<div>Matias Mancilla (MM) - Soluciones Cloud CCY0010</div></header>
<main>
<img src="https://$BUCKET.s3.amazonaws.com/static/logo.svg" alt="Logo desde S3" width="220">
<h2>Respuesta servida por la capa de aplicacion</h2>
<table>
<tr><td>Instancia EC2</td><td>$ID</td></tr>
<tr><td>Zona de disponibilidad</td><td>$AZ</td></tr>
<tr><td>IP privada</td><td>$IP</td></tr>
<tr><td>Capa de datos (RDS MySQL Multi-AZ)</td><td><?php
\$s = @fsockopen("$RDS_ENDPOINT", 3306, \$en, \$es, 3);
if (\$s) { echo '<span class="ok">Conexion OK al puerto 3306</span>'; fclose(\$s); }
else { echo '<span class="err">Sin conexion: ' . \$es . '</span>'; } ?></td></tr>
<tr><td>Recursos estaticos</td><td>Logo y CSS cargados desde Amazon S3</td></tr>
<tr><td>Hora del servidor</td><td><?php echo date('d-m-Y H:i:s'); ?> UTC</td></tr>
</table>
<p>Recarga la pagina: el ALB reparte las solicitudes entre las instancias de ambas AZ.</p>
</main>
<footer>ALB-MM -> ASG-MM (EC2) -> rds-mm | Bucket: $BUCKET</footer>
</body></html>
EOT
rm -f /var/www/html/index.html
systemctl restart httpd
