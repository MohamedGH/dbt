# GitHub Actions → BigQuery sans clé JSON (Workload Identity Federation)

Ce guide configure le workflow manuel `.github/workflows/dbt-bigquery-deploy.yml`. Il utilise GitHub OIDC et Workload Identity Federation (WIF) pour obtenir des identifiants Google Cloud temporaires. Aucun secret de clé de compte de service n'est stocké dans GitHub.

> Les commandes ci-dessous sont des commandes PowerShell indépendantes. Remplace le projet GCP avant de les exécuter. Elles supposent que ton compte Google possède les droits d'administration nécessaires pour créer des comptes de service, des pools WIF et des liaisons IAM.

## 1. Préparer le projet GCP

Le projet doit être associé à un compte de facturation. Active les API nécessaires :

```powershell
$ProjectId = "ton-project-id"
$ProjectNumber = (gcloud projects describe $ProjectId --format="value(projectNumber)")
$ServiceAccount = "github-dbt-deploy@$ProjectId.iam.gserviceaccount.com"
gcloud services enable iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com bigquery.googleapis.com --project $ProjectId
gcloud iam service-accounts create github-dbt-deploy --project $ProjectId --display-name "GitHub dbt deployment"
```

## 2. Créer le Workload Identity Pool et le fournisseur GitHub

```powershell
gcloud iam workload-identity-pools create github-actions --project $ProjectId --location global --display-name "GitHub Actions"
gcloud iam workload-identity-pools providers create-oidc github-dbt --project $ProjectId --location global --workload-identity-pool github-actions --display-name "MohamedGH dbt main" --attribute-mapping "google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref" --attribute-condition "assertion.repository == 'MohamedGH/dbt' && assertion.ref == 'refs/heads/main'" --issuer-uri "https://token.actions.githubusercontent.com"
$Provider = (gcloud iam workload-identity-pools providers describe github-dbt --project $ProjectId --location global --workload-identity-pool github-actions --format="value(name)")
```

La condition limite l'identité fédérée au dépôt `MohamedGH/dbt` et à la branche `main`.

## 3. Autoriser GitHub à utiliser le compte de service

```powershell
gcloud iam service-accounts add-iam-policy-binding $ServiceAccount --project $ProjectId --role "roles/iam.workloadIdentityUser" --member "principalSet://iam.googleapis.com/projects/$ProjectNumber/locations/global/workloadIdentityPools/github-actions/attribute.repository/MohamedGH/dbt"
```

## 4. Accorder les rôles BigQuery

Pour un projet de démonstration **dédié à cet exercice uniquement**, accorde les deux rôles suivants au compte de service :

```powershell
gcloud projects add-iam-policy-binding $ProjectId --member "serviceAccount:$ServiceAccount" --role "roles/bigquery.jobUser"
gcloud projects add-iam-policy-binding $ProjectId --member "serviceAccount:$ServiceAccount" --role "roles/bigquery.dataEditor"
```

`BigQuery Job User` autorise l'exécution des jobs. `BigQuery Data Editor` au niveau du projet autorise la création et la modification des datasets et tables du projet : ce périmètre est large. N'utilise cette configuration que dans un projet isolé pour le portfolio.

Dans un projet partagé, conserve `BigQuery Job User` au niveau du projet, pré-crée les datasets `raw`, `staging`, `intermediate` et `marts`, puis attribue `BigQuery Data Editor` uniquement sur ces quatre datasets au compte de service.

## 5. Déclarer les variables du dépôt GitHub

Dans GitHub : **Settings → Secrets and variables → Actions → Variables → New repository variable**.

Crée les variables suivantes (aucune n'est une clé privée) :

| Nom | Valeur |
| --- | --- |
| `GCP_PROJECT_ID` | Valeur de `$ProjectId` |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | Valeur de `$Provider` |
| `GCP_SERVICE_ACCOUNT` | Valeur de `$ServiceAccount` |
| `DBT_BIGQUERY_LOCATION` | `EU` ou la région réelle des datasets |
| `DBT_DATASET` | `marketplace_analytics` |

Ne crée pas de clé JSON de compte de service. Le workflow s'authentifie avec le jeton OIDC émis par GitHub et la fédération configurée dans GCP.

## 6. Lancer le build

1. Ouvre l'onglet **Actions** du dépôt.
2. Sélectionne **dbt BigQuery build**.
3. Clique sur **Run workflow** avec la branche `main`.
4. Vérifie les étapes `dbt debug` et `dbt build --full-refresh`.

Le build charge les seeds, crée les datasets et les modèles puis exécute les tests. Le workflow est volontairement manuel : les relances ne génèrent pas de coûts BigQuery à chaque simple push Git.

## 7. Après le build

Vérifie dans BigQuery que les datasets `raw`, `staging`, `intermediate` et `marts` existent. Puis suis [le guide du tableau de bord Looker Studio](looker-studio-dashboard.md).

Références :
- [GitHub Actions : OIDC vers Google Cloud](https://docs.github.com/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-google-cloud-platform)
- [Google auth action : Workload Identity Federation](https://github.com/google-github-actions/auth)
- [Rôles IAM BigQuery](https://cloud.google.com/bigquery/docs/access-control)
