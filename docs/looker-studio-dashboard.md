# Tableau de bord Marketplace — Looker Studio

Ce guide décrit la création du tableau de bord connecté aux tables BigQuery produites par dbt. Le rapport est à créer dans le compte Looker Studio de l'utilisateur : le projet ne contient pas de rapport publié ni d'identifiants Google.

## Pré-requis

1. Avoir exécuté `dbt build --full-refresh` avec succès.
2. Disposer d'un projet Google Cloud associé à un compte de facturation.
3. Avoir accès en lecture aux tables du dataset `marts` et le droit d'exécuter des jobs BigQuery dans le projet de facturation.

La documentation Google indique les rôles `BigQuery Data Viewer` sur les données et `BigQuery Job User` sur le projet de facturation. Avec les identifiants du propriétaire de la source, les lecteurs du rapport n'ont pas besoin de droits BigQuery individuels ; avec les identifiants du lecteur, chaque lecteur doit disposer des droits requis. Les requêtes Looker Studio peuvent entraîner des coûts BigQuery.

## Connexion des sources

Dans [Looker Studio](https://lookerstudio.google.com/), crée un rapport vierge, puis ajoute trois sources avec le connecteur BigQuery :

| Nom de source dans le rapport | Projet | Dataset | Table |
| --- | --- | --- | --- |
| Marketplace — ventes quotidiennes | Ton projet GCP | `marts` | `mart_daily_sales` |
| Marketplace — vendeurs | Ton projet GCP | `marts` | `mart_seller_performance` |
| Marketplace — produits | Ton projet GCP | `marts` | `mart_product_performance` |

Choisis le projet de facturation explicitement. Pour une démonstration personnelle, le mode « Identifiants du propriétaire » est simple ; contrôle soigneusement avec qui le rapport est partagé.

## Page 1 — Vue d'ensemble commerciale

### Cartes KPI (source : ventes quotidiennes)

| Libellé | Champ / formule | Format |
| --- | --- | --- |
| Chiffre d'affaires reconnu | `SUM(recognized_revenue)` | EUR |
| GMV | `SUM(gross_merchandise_value)` | EUR |
| Commandes reconnues | `SUM(eligible_orders_count)` | Nombre |
| Panier moyen | `SUM(recognized_revenue) / SUM(eligible_orders_count)` | EUR |
| Marge brute | `SUM(gross_profit)` | EUR |
| Taux de marge brute | `SUM(gross_profit) / SUM(net_merchandise_revenue)` | Pourcentage |

Le taux de marge doit être calculé à partir des sommes, et non par la moyenne simple des taux par jour/région/canal. Les frais de livraison sont inclus dans le chiffre d'affaires reconnu mais exclus de la marge brute, car aucun coût logistique n'est fourni.

### Graphiques

1. **Série temporelle** : dimension `order_date`, métrique `SUM(recognized_revenue)`.
2. **Barres par région** : dimension `customer_region`, métrique `SUM(recognized_revenue)`.
3. **Répartition par canal** : dimension `sales_channel`, métrique `SUM(recognized_revenue)`.
4. **Table de détail** : date, région, canal, nombre de commandes, GMV, remises, revenu reconnu et marge brute.

### Filtres

Ajoute un contrôle de période basé sur `order_date`, puis des listes déroulantes `customer_region` et `sales_channel`.

## Page 2 — Performance vendeurs

Source : `mart_seller_performance`.

- Tableau : vendeur, région, niveau, commandes éligibles, unités vendues, revenu articles, COGS, marge brute et taux de marge.
- Histogramme horizontal : `seller_name` par `SUM(recognized_item_revenue)`.
- Indicateurs : revenu articles, unités vendues et marge brute.
- Tri décroissant par revenu articles.

Le revenu vendeur exclut les frais de livraison, qui sont enregistrés à l'échelle de la commande et ne sont pas attribués arbitrairement à un vendeur.

## Page 3 — Performance produits

Source : `mart_product_performance`.

- Tableau des produits : catégorie, marque, unités, commandes, GMV, remises, revenu net, COGS et marge.
- Barres : top produits par revenu net.
- Barres : marge brute par catégorie.
- Contrôles : catégorie, marque et statut actif.

## Contrôles de cohérence avant publication

- La somme du revenu reconnu de la page 1 doit correspondre à `SUM(recognized_revenue)` dans `fct_orders`.
- Le revenu articles vendeur doit correspondre à la somme du revenu articles dans `fct_order_items`.
- Le revenu articles produit doit correspondre à la somme du revenu articles dans `fct_order_items`.
- Les commandes annulées et remboursées restent visibles dans les tables de faits, mais ne contribuent pas au chiffre d'affaires reconnu.

## Publication et partage

Renomme le rapport **Marketplace Analytics — Commercial Performance**, vérifie les plages de dates et les formats monétaires, puis partage-le avec les destinataires autorisés. Évite de partager des identifiants de service account ou des fichiers JSON dans le rapport ou le dépôt.

## Liens utiles

- [Créer une source BigQuery dans Looker Studio](https://docs.cloud.google.com/data-studio/connect-to-google-bigquery)
- [Guide de démarrage Looker Studio](https://docs.cloud.google.com/data-studio/quick-start-guide)
