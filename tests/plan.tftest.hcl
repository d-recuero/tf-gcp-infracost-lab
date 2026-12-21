mock_provider "google" {}

run "offline_plan_guardrails" {
  command = plan

  assert {
    condition     = google_storage_bucket.backups.public_access_prevention == "enforced"
    error_message = "El bucket de backups debe mantener public_access_prevention = enforced."
  }

  assert {
    condition     = google_storage_bucket.backups.uniform_bucket_level_access == true
    error_message = "El bucket de backups debe mantener uniform_bucket_level_access = true."
  }

  assert {
    condition     = length(google_storage_bucket.backups.lifecycle_rule) > 0
    error_message = "Guardrail FinOps: el bucket STANDARD debe incluir al menos una política de lifecycle."
  }

  assert {
    condition     = length(google_compute_instance.app_vm.network_interface[0].access_config) == 0
    error_message = "La VM no debe exponer IP pública directa (bloque access_config vacío)."
  }
}

run "block_regional_sql_in_dev" {
  command = plan

  variables {
    environment           = "dev"
    sql_availability_type = "REGIONAL"
  }

  expect_failures = [
    google_sql_database_instance.app_db,
  ]
}
