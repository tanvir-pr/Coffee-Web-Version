variable "aws_region" {
  description = "AWS region (course lab: eu-central-1)."
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Short prefix for resource names."
  type        = string
  default     = "crema"
}

variable "environment" {
  description = "Deployment label (e.g. lab)."
  type        = string
  default     = "lab"
}

variable "budget_email" {
  description = "Email for the $10 AWS Budget alert (required for deploy)."
  type        = string
}

variable "ecs_instance_type" {
  description = "EC2 instance type for the ECS capacity Auto Scaling Group."
  type        = string
  default     = "t3.small"
}

variable "ecs_capacity_desired" {
  description = "Desired EC2 instances in the ECS cluster ASG."
  type        = number
  default     = 2
}

variable "ecs_capacity_min" {
  type    = number
  default = 2
}

variable "ecs_capacity_max" {
  type    = number
  default = 4
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "api_image_tag" {
  description = "Tag for the API ECR image (build and push before apply or on update)."
  type        = string
  default     = "latest"
}

variable "web_image_tag" {
  description = "Tag for the web ECR image."
  type        = string
  default     = "latest"
}

variable "cors_extra_origins" {
  description = "Optional comma-separated extra CORS origins (e.g. custom domain)."
  type        = string
  default     = ""
}
variable "enable_interface_endpoints" {
  description = "Create ECR/SSM/Logs interface VPC endpoints (~$6/day). Not needed while ECS hosts have public IPs."
  type        = bool
  default     = false
}
