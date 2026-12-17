# Marketplace Analytics — BigQuery + dbt

Mini Data Warehouse Marketplace de démonstration inspiré des problématiques d'une marketplace de bricolage / maison. Projet de portfolio autonome avec données synthétiques, dbt Core et Google BigQuery.

> **Périmètre pédagogique** : les données et noms sont fictifs. Le modèle illustre une architecture analytique de type marketplace ; il ne décrit pas le système d'information ni les chiffres réels d'ADEO.

## Objectifs

- Centraliser commandes, lignes de commande, clients, vendeurs et produits.
- Transformer les données brutes en modèles analytiques testés.
- Calculer GMV, chiffre d'affaires reconnu, remises, coût des produits et marge.
- Suivre les ventes quotidiennes et les performances vendeurs / produits.
- Exposer des tables prêtes à connecter dans Looker Studio.
- Démontrer les bonnes pratiques dbt : sources, staging, intermediate, marts, documentation, tests et CI.

## Architecture

```text
CSV seeds (jeu de démonstration)
          |
          v
   BigQuery dataset: raw
          |
          v
   staging (vues typées / nettoyées)
          |
          v
 intermediate (jointures et règles métier)
          |
          +--------------------------+
          |             |            |
          v             v            v
    dimensions       facts        marts BI
                                  - daily sales
                                  - seller performance
                                  - product performance
```

| Couche | Contenu | Matérialisation |
| --- | --- | --- |
| `raw` | 5 seeds CSV : commandes, lignes, produits, vendeurs, clients | Tables BigQuery |
| `staging` | Renommage, typage, normalisation | Vues |
| `intermediate` | Enrichissement des lignes par produit, commande et vendeur | Vues |
| `marts` | Dimensions, faits et indicateurs BI | Tables |

Le macro `generate_schema_name` conserve les noms de datasets définis dans `dbt_project.yml` (`raw`, `staging`, `intermediate`, `marts`) au lieu de les préfixer avec le dataset cible.

## Modèle de données

- **Sources** : `raw_orders`, `raw_order_items`, `raw_products`, `raw_sellers`, `raw_customers`.
- **Dimensions** : `dim_customers`, `dim_products`, `dim_sellers`.
- **Faits** : `fct_orders` (une ligne par commande), `fct_order_items` (une ligne par article commandé).
- **Marts BI** : `mart_daily_sales` (date / région / canal), `mart_seller_performance` (vendeur), `mart_product_performance` (produit).

Voir [docs/data-model.md](docs/data-model.md) pour les grains, relations et définitions métier.

## Prérequis

- Python 3.10+ compatible avec la version de dbt sélectionnée.
- Git.
- Google Cloud CLI (`gcloud`) pour l'authentification locale.
- Un projet Google Cloud avec BigQuery API activée et un compte de facturation associé.
- Droits BigQuery de lecture, création de tables et exécution de jobs.

Le profil local par défaut utilise OAuth via `gcloud` : aucun fichier de clé JSON n'est nécessaire pour le développement local. Un profil de compte de service est fourni en alternative pour les exécutions automatisées. Ne place jamais de clé JSON dans le dépôt Git.

BigQuery est un service payant. Même si ce jeu de démonstration est petit, les requêtes lancées par dbt et Looker Studio peuvent générer des coûts. Surveille les quotas et la facturation.

## Installation — Windows PowerShell

Depuis le dossier cloné :

```powershell
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\Activate.ps1
New-Item -ItemType Directory -Force "$HOME\.dbt" | Out-Null; Copy-Item .\profiles.yml.example "$HOME\.dbt\profiles.yml" -Force
gcloud auth login
gcloud auth application-default login --scopes=https://www.googleapis.com/auth/bigquery,https://www.googleapis.com/auth/cloud-platform
```

Définis le projet GCP et la région dans la session PowerShell (remplace l'identifiant) :

```powershell
$env:GCP_PROJECT_ID = "ton-project-id"
$env:DBT_DATASET = "marketplace_analytics"
$env:DBT_BIGQUERY_LOCATION = "EU"
```

Le dataset de configuration dbt `marketplace_analytics` sert de cible par défaut ; le macro de schéma crée les datasets fonctionnels `raw`, `staging`, `intermediate` et `marts`.

## Autorisations Google Cloud

Pour un environnement de démonstration dédié, l'identité utilisée pour dbt doit pouvoir exécuter des jobs et créer / modifier les tables. Configure les rôles suivants dans IAM :

- **BigQuery User** (`roles/bigquery.user`) au niveau du projet : jobs BigQuery et création de datasets.
- **BigQuery Data Editor** (`roles/bigquery.dataEditor`) sur les datasets utilisés : création, lecture et mise à jour des tables / vues.

Pour un projet partagé ou de production, limite Data Editor aux seuls datasets nécessaires et applique le principe du moindre privilège. La documentation Google détaille les [rôles BigQuery](https://cloud.google.com/bigquery/docs/access-control).

## Déploiement local

Le script PowerShell active l'API BigQuery, vérifie l'authentification, contrôle la connexion dbt, construit les modèles, charge les seeds, exécute les tests et génère la documentation.

```powershell
.\scripts\deploy.ps1 -ProjectId "ton-project-id" -Location "EU"
```

Le script suppose que les autorisations IAM sont déjà accordées à l'identité OAuth active. Il ne crée pas de clé de compte de service et ne modifie pas les rôles IAM.

## Commandes dbt manuelles

```bash
dbt debug
dbt build --full-refresh
dbt docs generate
dbt docs serve
```

`dbt build --full-refresh` charge les seeds dans le dataset `raw`, construit les modèles dans l'ordre des dépendances et exécute les tests associés. Les datasets sont créés par dbt si l'identité possède les autorisations nécessaires.

Pour cibler une couche :

```bash
dbt build --select staging
dbt build --select intermediate+
dbt build --select marts
dbt test
```

## KPI disponibles

- **GMV** : valeur brute des articles commandés, avant remises.
- **Remises** : remises au niveau article + remise au niveau commande.
- **Net merchandise revenue** : GMV éligible diminué des remises, sans frais de livraison.
- **Chiffre d'affaires reconnu** : net merchandise revenue + frais de livraison pour les commandes au statut `paid`, `shipped` ou `delivered`.
- **COGS** : coût d'achat des unités vendues.
- **Marge brute** : revenu net marchandises - COGS. Les frais de livraison sont exclus de la marge faute de coût logistique disponible.
- **Performance vendeur** : commandes, lignes, unités, revenus articles, COGS et marge brute.
- **Performance produit** : commandes, unités, GMV, remises, revenu net, COGS et marge brute par produit.

Les commandes `cancelled` et `refunded` sont conservées dans les faits pour le suivi opérationnel mais contribuent à zéro au chiffre d'affaires reconnu. Les commandes `processing` ne sont pas reconnues comme ventes dans cet exemple.

## Dashboard Looker Studio

Le guide [docs/looker-studio-dashboard.md](docs/looker-studio-dashboard.md) décrit les trois sources BigQuery, les KPI, les graphiques, les filtres et les contrôles de réconciliation pour construire le rapport **Marketplace Analytics — Commercial Performance**.

Les tables à connecter depuis le dataset `marts` :
- `mart_daily_sales`
- `mart_seller_performance`
- `mart_product_performance`

## Qualité et CI

Les tests dbt couvrent notamment :
- unicité et non-nullité des clés ;
- relations entre faits et dimensions ;
- statuts de commande autorisés ;
- quantités et revenus non négatifs ;
- réconciliation du chiffre d'affaires journalier avec le fait des commandes ;
- réconciliation des revenus produit et vendeur avec le fait des lignes de commande.

Le workflow GitHub Actions `.github/workflows/dbt-validate.yml` installe la version dbt du fichier `requirements.txt`, puis exécute `dbt parse` et `dbt ls`. Cette CI valide la structure, les configurations et la découverte des modèles sans identifiants GCP. Le `dbt compile`, `dbt debug` et le vrai `dbt build` doivent être exécutés dans un environnement BigQuery authentifié : le simple flag `--no-introspect` ne dispense pas de credentials dans l'adaptateur BigQuery.

## Arborescence

```text
.
├── .github/workflows/dbt-validate.yml
├── docs/
│   ├── data-model.md
│   └── looker-studio-dashboard.md
├── macros/generate_schema_name.sql
├── models/
│   ├── sources.yml
│   ├── staging/
│   ├── intermediate/
│   └── marts/
├── scripts/deploy.ps1
├── seeds/
├── tests/
├── dbt_project.yml
├── profiles.yml.example
├── profiles.service-account.yml.example
└── requirements.txt
```

## Limites / pistes d'évolution

Ce projet est un socle de portfolio, pas une plateforme de production. Pour aller plus loin : ingestion incrémentale, gestion des événements tardifs, snapshots SCD2, retours/remboursements détaillés, coûts logistiques, tests de fraîcheur, orchestrateur (Cloud Composer / Airflow), CI authentifiée via Workload Identity Federation et actualisation planifiée du dashboard.
