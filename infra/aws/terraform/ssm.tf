resource "random_password" "jwt_secret" {
  length  = 48
  special = true
}

resource "random_password" "kds_token" {
  length  = 32
  special = false
}

resource "aws_ssm_parameter" "jwt_secret" {
  name  = "/${var.project_name}/${var.environment}/jwt_secret"
  type  = "SecureString"
  value = random_password.jwt_secret.result
}

resource "aws_ssm_parameter" "kds_token" {
  name  = "/${var.project_name}/${var.environment}/kds_token"
  type  = "SecureString"
  value = random_password.kds_token.result
}

resource "aws_ssm_parameter" "database_url" {
  name  = "/${var.project_name}/${var.environment}/database_url"
  type  = "SecureString"
  value = local.database_url
}