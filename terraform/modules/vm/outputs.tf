output "internal_ip" {
  value = google_compute_instance.vm.network_interface[0].network_ip
}

output "vm_name" {
  value = google_compute_instance.vm.name
}
