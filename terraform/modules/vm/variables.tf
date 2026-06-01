variable "vm_name" {
  type = string
}

variable "machine_type" {
  type = string
}

variable "zone" {
  type = string
}

variable "project_id" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "startup_script" {
  type = string
}

variable "assign_public_ip" {
  type    = bool
  default = false
}

variable "public_ip" {
  type    = string
  default = null
}

variable "tags" {
  type    = list(string)
  default = []
}
