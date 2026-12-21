# Laboratorio Terraform GCP + Infracost (Shift-Left FinOps)

Repositorio de portfolio para validar sintaxis, *guardrails* de seguridad/FinOps y plan de Terraform **sin credenciales reales de Google Cloud ni `apply`**, además de comentar automáticamente el **impacto económico (€/mes) de cada cambio en Pull Request** antes de hacer *merge* a `main`.

> **Guía paso a paso (instalación, prueba offline y adaptación a GCP real):** [d-recuero.github.io/guia-infracost.html](https://d-recuero.github.io/guia-infracost.html)
> **Demo en vivo:** consulta la [Pull Request #1 (`feat/scale-up-vm`)](https://github.com/d-recuero/tf-gcp-infracost-lab/pull/1) para ver el comentario automático real de Infracost comparando `e2-medium` frente a `n2-standard-4` en `europe-southwest1` (`+98 €/mes`, de `114 €` a `212 €/mes`).

---

## 1. Qué valida este laboratorio

| Recurso Terraform | Servicio Google Cloud | Sizing base (`main`) | Guardrail / Tipo de coste |
| :--- | :--- | :--- | :--- |
| `google_compute_instance.app_vm` | Compute Engine VM | `e2-medium` + boot disk `20 GB pd-balanced` | **Fijo (730 h/mes)** · sin IP pública (`access_config` vacío) |
| `google_compute_disk.app_data` | Persistent Disk | `100 GB pd-ssd` | **Fijo 24/7** *(se factura aunque la VM esté apagada)* |
| `google_sql_database_instance.app_db` | Cloud SQL PostgreSQL 16 | `db-custom-1-3840`, `ZONAL`, `20 GB PD_SSD` | **Fijo (730 h/mes)** · `precondition` bloquea `REGIONAL` fuera de `pro` |
| `google_storage_bucket.backups` | Cloud Storage | `STANDARD` (`europe-southwest1`) | **Variable por uso** · `public_access_prevention`, UBLA y *lifecycle* a `NEARLINE` (90 días) |

### Guardrails verificados en CI (`terraform test` con `mock_provider`)
- **Seguridad:** prevención de acceso público en GCS, `uniform_bucket_level_access` obligatorio y VM sin IP externa directa.
- **FinOps preventivo:** política de *lifecycle* obligatoria en buckets `STANDARD` y bloqueo mediante `lifecycle.precondition` (verificado con test negativo `expect_failures`) para impedir Alta Disponibilidad `REGIONAL` en Cloud SQL en entornos `dev`/`pre`.

---

## 2. Cómo leer el comentario de Infracost antes de aprobar una PR

Cada vez que una Pull Request modifica `.tf` o `.tfvars`, GitHub Actions calcula la línea base de `main` y publica el diferencial mensual en euros:

```text
Project: d-recuero/tf-gcp-infracost-lab

~ google_compute_instance.app_vm
  +€98 (€29 → €127)

    ~ Instance usage (Linux/UNIX, on-demand, e2-medium → n2-standard-4)
      +€98 (€27 → €125)

Monthly cost change for d-recuero/tf-gcp-infracost-lab
Amount:  +€98 (EUR) (€114 → €212)
Percent: +86%
```

Antes de aprobar o pulsar **Merge pull request**, revisa siempre estos **5 puntos**:

1. **Multiplica mentalmente por 12 (impacto anual):**
   Subir una máquina `+98 €/mes` compromete **`+1.176 €/año`** en un solo recurso. Pregúntate siempre si es `pro` o un entorno `dev`/`pre` donde basta una serie `e2`.
2. **Distingue coste fijo (`730 hours`) de coste por uso (`Cost depends on usage`):**
   - **Fijos (VM, Cloud SQL, Discos):** Google Cloud los factura 730 h/mes aunque tengan 0 peticiones.
   - **Variables (GCS, red, Cloud Run a escala cero):** `€0.00` no significa gratis; significa que dependerá del uso real.
3. **Recuerda la trampa de apagar VMs:**
   Detener (`STOPPED`) una VM deja de cobrar CPU y RAM, pero **los discos persistentes y las IPs estáticas reservadas siguen facturando el 100 %**.
4. **Vigila los 3 multiplicadores silenciosos en Google Cloud:**
   - **Familia de VM (`e2` → `n2`/`c3`):** pasar de vCPU compartida a dedicada multiplica por `>4x` el cómputo.
   - **Alta Disponibilidad en Cloud SQL (`ZONAL` → `REGIONAL`):** duplica exactamente (`x2`) instancia y disco (bloqueado aquí en `dev`/`pre`).
   - **Tipo de disco (`pd-balanced` → `pd-ssd`):** casi el doble por GB; reservar para cargas con I/O exigente.
5. **Ten presente qué NO ve Infracost:**
   Usa tarifas públicas **On-Demand** de la región (`europe-southwest1` Madrid es más cara que `europe-west1` Bélgica) y no descuenta CUDs ni acuerdos corporativos.

> **Regla de oro en PRs:** si Infracost marca subida (`+€...`), añade **1 frase en la descripción de la PR** justificando el motivo técnico.

---

## 3. Validación local sin credenciales de Google Cloud

```bash
terraform fmt -check -recursive -diff
terraform init -backend=false
terraform validate
terraform plan -refresh=false -input=false -lock=false
terraform test
```
