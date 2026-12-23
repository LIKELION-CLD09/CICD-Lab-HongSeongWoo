module "spring_app" {
  source       = "./modules/app"
  namespace    = "tf-modular-lab"
  app_name     = var.app_name
  image        = var.image
  replicas     = var.replicas
  app_version  = "v1"
  ingress_host = "modular.localhost"
}
