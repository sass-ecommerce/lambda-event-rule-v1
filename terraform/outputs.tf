output "event_rule_lambda_names" {
  description = "Nombres de las Lambdas consumidoras"
  value = {
    products    = module.event_rule_products.lambda_name
    collections = module.event_rule_collections.lambda_name
    categories  = module.event_rule_categories.lambda_name
    tenants     = module.event_rule_tenants.lambda_name
  }
}
