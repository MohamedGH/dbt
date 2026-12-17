param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z][a-z0-9-]{4,28}[a-z0-9]$')]
    [string]$ProjectId,

    [ValidateSet('EU', 'US', 'europe-west1', 'europe-west4', 'us-central1')]
    [string]$Location = 'EU',

    [string]$Dataset = 'marketplace_analytics'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Assert-Command {
    param([string]$Name)
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Commande introuvable : $Name. Installe Google Cloud CLI ou dbt-bigquery puis relance."
    }
}

Write-Host "== Marketplace Analytics / BigQuery ==" -ForegroundColor Cyan
Assert-Command 'gcloud'
Assert-Command 'dbt'

Write-Host "Projet GCP : $ProjectId"
Write-Host "Région BigQuery : $Location"

$activeAccount = (& gcloud auth list --filter='status:ACTIVE' --format='value(account)' 2>$null)
if (-not $activeAccount) {
    throw "Aucun compte gcloud actif. Exécute d'abord : gcloud auth login"
}

$adcToken = (& gcloud auth application-default print-access-token 2>$null)
if (-not $adcToken) {
    throw "Identifiants ADC absents. Exécute d'abord : gcloud auth application-default login"
}
$adcToken = $null

$env:GCP_PROJECT_ID = $ProjectId
$env:DBT_DATASET = $Dataset
$env:DBT_BIGQUERY_LOCATION = $Location

Write-Host "Activation de l'API BigQuery..."
& gcloud services enable bigquery.googleapis.com --project $ProjectId
if ($LASTEXITCODE -ne 0) { throw "Impossible d'activer l'API BigQuery. Vérifie les droits Service Usage Admin." }

Write-Host "Vérification de la configuration dbt..."
& dbt debug
if ($LASTEXITCODE -ne 0) { throw "dbt debug a échoué. Vérifie ~/.dbt/profiles.yml, le projet et les rôles IAM." }

Write-Host "Chargement des seeds, construction des modèles et exécution des tests..."
& dbt build --full-refresh
if ($LASTEXITCODE -ne 0) { throw "dbt build a échoué. Consulte target/run_results.json et les logs dbt." }

Write-Host "Génération de la documentation..."
& dbt docs generate
if ($LASTEXITCODE -ne 0) { throw "dbt docs generate a échoué." }

Write-Host "Déploiement dbt terminé." -ForegroundColor Green
Write-Host "Datasets attendus : raw, staging, intermediate, marts."
Write-Host "Pour ouvrir la documentation : dbt docs serve"
