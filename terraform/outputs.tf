# URL pública entregada por el Application Load Balancer.
output "application_url" { value = "http://${aws_lb.this.dns_name}" }
output "backend_ecr_repository" { value = aws_ecr_repository.backend.repository_url }
output "frontend_ecr_repository" { value = aws_ecr_repository.frontend.repository_url }
output "postgres_endpoint" { value = aws_db_instance.postgres.address }
