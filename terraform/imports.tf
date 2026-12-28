# Adopción de los consumidores que creó lambda-users-products-v1, que los suelta
# de su state con removed { destroy = false }. Una vez importados, estos bloques
# no hacen nada; se quedan para los ambientes que aún no lo aplicaron (prod).

locals {
  # Solo los consumidores que YA existen en cada ambiente, con el target id que
  # EventBridge generó para su regla (hace falta para importarlo). Los que no
  # están aquí se crean: importar algo que no existe hace fallar el plan.
  adopted_target_ids = {
    dev = {
      products    = "terraform-jw9brb9DnySKJ1PbqMWikcUL7Z"
      collections = "terraform-krudUeJZ7Szg9twxVx01MvCdXD"
      categories  = "terraform-joNrc69tgmnTJMP6bpz3kQklE0"
      tenants     = "terraform-BYxsdrkZb58yNEAksFycIolhYI"
    }
    staging = {}
    prod = {
      products = "terraform-tCf7nwLB7x69f0ikgn08CEgfFH"
    }
  }[local.stage]

  # { products = { products = <target id> }, … }, vacío si hay que crearlo.
  adopt = {
    for consumer in ["products", "collections", "categories", "tenants"] :
    consumer => { for name, id in local.adopted_target_ids : name => id if name == consumer }
  }
}

import {
  for_each = local.adopt.products
  to       = module.event_rule_products.module.lambda.aws_lambda_function.this
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.products
  to       = module.event_rule_products.module.lambda.aws_cloudwatch_log_group.this
  id       = "/aws/lambda/${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.products
  to       = module.event_rule_products.module.lambda.aws_lambda_permission.this["allow_eventbridge"]
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01/allow_eventbridge"
}

import {
  for_each = local.adopt.products
  to       = module.event_rule_products.aws_cloudwatch_event_target.this
  id       = "${local.project}-event-bus-${local.stage}/${local.project}-rule-${each.key}-${local.stage}/${each.value}"
}

import {
  for_each = local.adopt.collections
  to       = module.event_rule_collections.module.lambda.aws_lambda_function.this
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.collections
  to       = module.event_rule_collections.module.lambda.aws_cloudwatch_log_group.this
  id       = "/aws/lambda/${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.collections
  to       = module.event_rule_collections.module.lambda.aws_lambda_permission.this["allow_eventbridge"]
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01/allow_eventbridge"
}

import {
  for_each = local.adopt.collections
  to       = module.event_rule_collections.aws_cloudwatch_event_target.this
  id       = "${local.project}-event-bus-${local.stage}/${local.project}-rule-${each.key}-${local.stage}/${each.value}"
}

import {
  for_each = local.adopt.categories
  to       = module.event_rule_categories.module.lambda.aws_lambda_function.this
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.categories
  to       = module.event_rule_categories.module.lambda.aws_cloudwatch_log_group.this
  id       = "/aws/lambda/${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.categories
  to       = module.event_rule_categories.module.lambda.aws_lambda_permission.this["allow_eventbridge"]
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01/allow_eventbridge"
}

import {
  for_each = local.adopt.categories
  to       = module.event_rule_categories.aws_cloudwatch_event_target.this
  id       = "${local.project}-event-bus-${local.stage}/${local.project}-rule-${each.key}-${local.stage}/${each.value}"
}

import {
  for_each = local.adopt.tenants
  to       = module.event_rule_tenants.module.lambda.aws_lambda_function.this
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.tenants
  to       = module.event_rule_tenants.module.lambda.aws_cloudwatch_log_group.this
  id       = "/aws/lambda/${local.project}-lambda-event-rule-${each.key}-${local.stage}-01"
}

import {
  for_each = local.adopt.tenants
  to       = module.event_rule_tenants.module.lambda.aws_lambda_permission.this["allow_eventbridge"]
  id       = "${local.project}-lambda-event-rule-${each.key}-${local.stage}-01/allow_eventbridge"
}

import {
  for_each = local.adopt.tenants
  to       = module.event_rule_tenants.aws_cloudwatch_event_target.this
  id       = "${local.project}-event-bus-${local.stage}/${local.project}-rule-${each.key}-${local.stage}/${each.value}"
}
