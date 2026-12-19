# Región donde se crearán los recursos.
variable "aws_region" { default = "us-east-1" }
# Prefijo común para nombrar los recursos.
variable "project_name" { default = "parking-demo" }
# Imágenes publicadas previamente en ECR.
variable "backend_image" { default = "" }
variable "frontend_image" { default = "" }
# Contraseña temporal de PostgreSQL; no debe subirse al repositorio.
variable "db_password" { sensitive = true }

