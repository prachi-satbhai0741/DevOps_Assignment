resource "google_compute_instance" "vm" {
  name         = var.vm_name
  machine_type = var.machine_type
  zone         = var.zone
  project      = var.project_id

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 20
    }
  }

  network_interface {
    subnetwork = var.subnet_id

    access_config {
      nat_ip = var.assign_public_ip ? var.public_ip : null
    }
  }

  metadata = {
    startup-script = var.startup_script
  }

  tags = var.tags
}
