# Una carpeta por consumidor, cada una con el módulo compartido
# ctv-infraestructura-aws/modules/lambda y el rol compartido. Las reglas, el bus
# y las tablas -read son de ctv-infraestructura-aws; aquí se crea el target.

module "event_rule_products" {
  source = "./event-rule-products"

  project    = local.project
  role_arn   = data.aws_ssm_parameter.lambda_role_arn.value
  stage      = local.stage
  aws_region = var.aws_region
  tags       = local.tags
}

module "event_rule_collections" {
  source = "./event-rule-collections"

  project    = local.project
  role_arn   = data.aws_ssm_parameter.lambda_role_arn.value
  stage      = local.stage
  aws_region = var.aws_region
  tags       = local.tags
}

module "event_rule_categories" {
  source = "./event-rule-categories"

  project    = local.project
  role_arn   = data.aws_ssm_parameter.lambda_role_arn.value
  stage      = local.stage
  aws_region = var.aws_region
  tags       = local.tags
}

module "event_rule_tenants" {
  source = "./event-rule-tenants"

  project    = local.project
  role_arn   = data.aws_ssm_parameter.lambda_role_arn.value
  stage      = local.stage
  aws_region = var.aws_region
  tags       = local.tags
}
