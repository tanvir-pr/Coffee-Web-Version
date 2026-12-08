output "app_url" {
  description = "Public HTTP URL for the coffee shop (ALB)."
  value       = "http://${aws_lb.main.dns_name}"
}

output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "api_health_url" {
  value = "http://${aws_lb.main.dns_name}/health"
}

output "ecr_api_repository_url" {
  value = aws_ecr_repository.api.repository_url
}

output "ecr_web_repository_url" {
  value = aws_ecr_repository.web.repository_url
}

output "s3_assets_bucket" {
  value = aws_s3_bucket.assets.id
}

output "lambda_image_processor_name" {
  value = aws_lambda_function.image_processor.function_name
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "rds_endpoint" {
  description = "PostgreSQL hostname (private — API connects via DATABASE_URL in SSM)."
  value       = aws_db_instance.postgres.address
}