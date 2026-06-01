provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

module "vpc" {
  source      = "./modules/vpc"
  project_id  = var.project_id
  region      = var.region
  subnet_cidr = var.subnet_cidr
}

module "firewall" {
  source      = "./modules/firewall"
  project_id  = var.project_id
  vpc_id      = module.vpc.vpc_id
  subnet_cidr = var.subnet_cidr
}

module "api_gateway" {
  source           = "./modules/vm"
  vm_name          = "api-gateway"
  machine_type     = var.machine_type
  zone             = var.zone
  project_id       = var.project_id
  subnet_id        = module.vpc.subnet_id
  assign_public_ip = true
  tags             = ["api-gateway"]
  startup_script   = file("${path.module}/../scripts/setup_gateway.sh")
}

module "iii_engine" {
  source         = "./modules/vm"
  vm_name        = "iii-engine"
  machine_type   = var.machine_type
  zone           = var.zone
  project_id     = var.project_id
  subnet_id      = module.vpc.subnet_id
  tags           = ["iii-engine"]
  startup_script = file("${path.module}/../scripts/start_engine.sh")
}

module "math_worker" {
  source         = "./modules/vm"
  vm_name        = "math-worker"
  machine_type   = var.machine_type
  zone           = var.zone
  project_id     = var.project_id
  subnet_id      = module.vpc.subnet_id
  tags           = ["worker"]
  startup_script = file("${path.module}/../scripts/start_math_worker.sh")
}

module "caller_worker" {
  source         = "./modules/vm"
  vm_name        = "caller-worker"
  machine_type   = var.machine_type
  zone           = var.zone
  project_id     = var.project_id
  subnet_id      = module.vpc.subnet_id
  tags           = ["worker"]
  startup_script = file("${path.module}/../scripts/start_caller_worker.sh")
}
