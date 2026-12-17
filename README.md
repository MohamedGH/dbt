# Marketplace Analytics — BigQuery + dbt

Mini Data Warehouse inspiré des problématiques d'une marketplace de bricolage / maison. Le projet est autonome grâce à des données synthétiques et peut être déployé dans Google BigQuery avec dbt Core.

> **Périmètre pédagogique** : les données et noms sont fictifs. Le modèle illustre une architecture analytique de type marketplace ; il ne décrit pas le système d'information ni les chiffres réels d'ADEO.

## Objectifs

- Centraliser commandes, lignes de commande, clients, vendeurs et produits.
- Transformer les données brutes en modèles analytiques testés.
- Calculer GMV, chiffre d'affaires reconnu, remises, coût des produits et marge.
- Suivre les ventes quotidiennes et la performance des vendeurs.
- Démontrer les bonnes pratiques dbt : sources, staging, modèles intermédiaires, marts, documentation et tests.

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
          +----------------------+
          |                      |
          v                      v
       dimensions             facts
          |                      |
          +----------+-----------+
                     v
               marts / KPI
        daily sales · seller performance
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
- **Marts** : `mart_daily_sales` (date / région client / canal) et `mart_seller_performance` (vendeur).

Voir [docs/data-model.md](docs/data-model.md) pour les grains, relations et définitions métier.

## Prérequis

- Python 3.10 à 3.13.
- Un projet Google Cloud avec l'API BigQuery activée et un compte de facturation associé.
- Un compte de service disposant au minimum des droits nécessaires pour créer des datasets/tables et lancer des jobs BigQuery (par exemple rôles BigQuery Job User au niveau projet et BigQuery Data Editor sur le périmètre de données).
- dbt Core via l'adaptateur `dbt-bigquery`.

Les commandes BigQuery peuvent générer des coûts selon le volume et la configuration du projet. Ce dataset de démonstration est petit, mais vérifie toujours les quotas et tarifs de ton environnement.

## Installation

### Windows PowerShell

Depuis le dossier cloné :

```powershell
py -3 -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
New-Item -ItemType Directory -Force "$HOME\.dbt" | Out-Null; Copy-Item .\profiles.yml.example "$HOME\.dbt\profiles.yml" -Force
```

Définis ensuite les variables d'environnement dans la session PowerShell (remplace les valeurs) :

```powershell
$env:GCP_PROJECT_ID = "ton-projet-gcp"
$env:DBT_DATASET = "marketplace_analytics"
$env:DBT_BIGQUERY_LOCATION = "EU"
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\chemin\vers\service-account.json"
```

### macOS / Linux

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
mkdir -p ~/.dbt && cp profiles.yml.example ~/.dbt/profiles.yml
export GCP_PROJECT_ID="ton-projet-gcp"
export DBT_DATASET="marketplace_analytics"
export DBT_BIGQUERY_LOCATION="EU"
export GOOGLE_APPLICATION_CREDENTIALS="/chemin/vers/service-account.json"
```

Le fichier de clé JSON du compte de service ne doit jamais être ajouté au dépôt. Le profil utilise le chemin fourni par `GOOGLE_APPLICATION_CREDENTIALS`.

## Exécution

Depuis la racine du projet, après configuration des identifiants :

```bash
dbt debug
dbt build --full-refresh
dbt docs generate
dbt docs serve
```

`dbt build --full-refresh` charge les seeds dans le dataset `raw`, construit les modèles dans l'ordre des dépendances et exécute les tests associés. Les datasets sont créés par dbt si le compte possède les autorisations nécessaires.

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
- **Performance vendeur** : commandes, lignes, unités, revenus, COGS et marge brute.

Les commandes `cancelled` et `refunded` sont conservées dans les faits pour le suivi opérationnel mais contribuent à zéro au chiffre d'affaires reconnu. Les commandes `processing` ne sont pas reconnues comme ventes dans cet exemple.

## Exemple de requête BigQuery

```sql
select
  order_date,
  customer_region,
  sales_channel,
  orders_count,
  recognized_revenue,
  gross_profit
from `ton-projet-gcp.marts.mart_daily_sales`
order by order_date desc;
```

## Qualité et CI

Les tests dbt couvrent notamment :
- unicité et non-nullité des clés ;
- relations entre faits et dimensions ;
- statuts de commande autorisés ;
- quantités et revenus non négatifs ;
- réconciliation du chiffre d'affaires journalier avec le fait des commandes.

Le workflow GitHub Actions `.github/workflows/dbt-validate.yml` installe dbt-bigquery et exécute `dbt parse` / `dbt ls` à chaque push et pull request. Cette validation ne se connecte pas à GCP : un déploiement réel nécessite les identifiants et droits BigQuery du projet cible.

## Arborescence

```text
.
├── .github/workflows/dbt-validate.yml
├── docs/data-model.md
├── macros/generate_schema_name.sql
├── models/
│   ├── sources.yml
│   ├── staging/
│   ├── intermediate/
│   └── marts/
├── seeds/
├── tests/
├── dbt_project.yml
├── profiles.yml.example
└── requirements.txt
```

## Limites / pistes d'évolution

Ce projet est un socle de portfolio, pas une plateforme de production. Pour aller plus loin : ingestion incrémentale, gestion des événements tardifs, snapshots SCD2, retours/remboursements détaillés, coûts logistiques, tests de fraîcheur, orchestrateur (Cloud Composer / Airflow), CI avec environnement BigQuery éphémère et exposition Looker Studio.
