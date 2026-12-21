variable "project_id" {
  description = "ID del proyecto GCP (ficticio para laboratorio CI/FinOps sin apply)"
  type        = string
  default     = "prj-lab-finops-demo"
}

variable "environment" {
  description = "Entorno de despliegue (dev, pre o pro). Controla guardrails FinOps como Cloud SQL HA"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "pre", "pro"], var.environment)
    error_message = "environment debe ser dev, pre o pro."
  }
}

variable "region" {
  description = "Región de GCP (afecta directamente a la tarifa por hora y GB)"
  type        = string
  default     = "europe-southwest1"
}

variable "zone" {
  description = "Zona de GCP para recursos zonales (VM y disco persistente)"
  type        = string
  default     = "europe-southwest1-a"
}

variable "offline_access_token" {
  description = "Token placeholder inofensivo para ejecutar 'terraform plan' sin credenciales reales en el laboratorio"
  type        = string
  default     = "offline-lab-no-credentials"
  sensitive   = true
}

variable "vm_machine_type" {
  description = "Tipo de máquina de Compute Engine (cámbialo en terraform.tfvars en una PR para ver el diff de costes)"
  type        = string
  default     = "e2-medium"
}

variable "data_disk_size_gb" {
  description = "Tamaño en GB del disco persistente SSD adicional"
  type        = number
  default     = 100
}

variable "sql_tier" {
  description = "Tier de la instancia Cloud SQL PostgreSQL"
  type        = string
  default     = "db-custom-1-3840"
}

variable "sql_availability_type" {
  description = "Disponibilidad de Cloud SQL: ZONAL (1 instancia) o REGIONAL (HA, duplica x2 cómputo y disco)"
  type        = string
  default     = "ZONAL"

  validation {
    condition     = contains(["ZONAL", "REGIONAL"], var.sql_availability_type)
    error_message = "sql_availability_type debe ser ZONAL o REGIONAL."
  }
}
