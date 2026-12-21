# 1. Disco persistente SSD adicional (se factura 24/7 aunque la VM esté apagada)
resource "google_compute_disk" "app_data" {
  name = "dsk-app-data-lab"
  type = "pd-ssd"
  zone = var.zone
  size = var.data_disk_size_gb
}

# 2. Instancia Compute Engine (recurso principal para probar el diff de machine_type en PR)
resource "google_compute_instance" "app_vm" {
  name         = "vm-app-lab"
  machine_type = var.vm_machine_type
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 20
      type  = "pd-balanced"
    }
  }

  attached_disk {
    source      = google_compute_disk.app_data.id
    device_name = "app-data"
  }

  network_interface {
    network = "default"
    # Sin bloque access_config -> sin IP pública externa
  }
}

# 3. Instancia Cloud SQL PostgreSQL (ZONAL vs REGIONAL multiplica x2 el coste)
resource "google_sql_database_instance" "app_db" {
  name                = "sql-app-lab"
  database_version    = "POSTGRES_16"
  region              = var.region
  deletion_protection = false

  settings {
    tier              = var.sql_tier
    edition           = "ENTERPRISE"
    availability_type = var.sql_availability_type
    disk_type         = "PD_SSD"
    disk_size         = 20
  }

  lifecycle {
    precondition {
      condition     = var.environment == "pro" || var.sql_availability_type == "ZONAL"
      error_message = "Guardrail FinOps: Cloud SQL en modo REGIONAL (HA x2 coste) solo está permitido en entorno pro."
    }
  }
}

# 4. Bucket Cloud Storage (coste variable por uso + lifecycle FinOps hacia NEARLINE a los 90 días)
resource "google_storage_bucket" "backups" {
  name                        = "${var.project_id}-backups"
  location                    = var.region
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }
  }
}
