locals {
  name_prefix = "${var.project_name}-${var.environment}"

  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24"]

  database_url = "postgresql+asyncpg://${aws_db_instance.postgres.username}:${random_password.db_password.result}@${aws_db_instance.postgres.address}:${aws_db_instance.postgres.port}/${aws_db_instance.postgres.db_name}"

  alb_cors_origin = "https://${aws_lb.main.dns_name}"
  cors_origins = trimspace(join(",", compact([
    "http://${aws_lb.main.dns_name}",
    local.alb_cors_origin,
    var.cors_extra_origins,
  ])))
}