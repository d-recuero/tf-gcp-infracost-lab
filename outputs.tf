output "vm_machine_type" {
  description = "Machine type configurado para la VM"
  value       = google_compute_instance.app_vm.machine_type
}

output "sql_availability_type" {
  description = "Modo de disponibilidad de Cloud SQL (ZONAL vs REGIONAL)"
  value       = google_sql_database_instance.app_db.settings[0].availability_type
}

output "backups_bucket_name" {
  description = "Nombre del bucket de backups"
  value       = google_storage_bucket.backups.name
}
