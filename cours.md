# Guide Complet dbt pour Data Engineers

## Table des matières

1. [Introduction à dbt](#1-introduction-à-dbt)
2. [Installation et Configuration](#2-installation-et-configuration)
3. [Architecture d'un projet dbt](#3-architecture-dun-projet-dbt)
4. [Les Sources de données](#4-les-sources-de-données)
5. [Les Modèles de données](#5-les-modèles-de-données)
6. [Matérialisation des modèles](#6-matérialisation-des-modèles)
7. [Jinja et Macros](#7-jinja-et-macros)
8. [Tests et Qualité des données](#8-tests-et-qualité-des-données)
9. [Documentation](#9-documentation)
10. [Seeds et Snapshots](#10-seeds-et-snapshots)
11. [Bonnes pratiques](#11-bonnes-pratiques)
12. [Commandes dbt essentielles](#12-commandes-dbt-essentielles)

---

## 1. Introduction à dbt

### Qu'est-ce que dbt ?

**dbt (data build tool)** est un outil de transformation de données qui permet aux équipes data de transformer les données dans leur entrepôt de données en utilisant du SQL et des pratiques de développement logiciel.

### Rôle dans l'écosystème data

```
┌─────────────────────────────────────────────────┐
│              Pipeline Moderne ELT               │
├─────────────────────────────────────────────────┤
│                                                 │
│  Extract (E) → Load (L) → Transform (T)        │
│                                    ↑            │
│                                  dbt            │
└─────────────────────────────────────────────────┘
```

**dbt gère le "T" dans ELT** :
- **Extract & Load** : Fait par des outils comme Fivetran, Airbyte, Stitch
- **Transform** : **C'est ici que dbt intervient**
- Les données brutes sont déjà dans le warehouse
- dbt les transforme directement dans le warehouse

### Avantages de dbt

✅ **Transformation simplifiée** : SQL + Jinja au lieu de code complexe  
✅ **Tests intégrés** : Vérifie la qualité des données automatiquement  
✅ **Documentation automatique** : Génère de la documentation interactive  
✅ **Versioning** : Utilise Git pour versionner les transformations  
✅ **Collaboration** : Équipes data travaillent ensemble sur le même code  
✅ **Modulaire** : Réutilisation de code via macros et packages  
✅ **Compatible** : Fonctionne avec tous les warehouses modernes

### Versions disponibles

| Version | Description | Usage |
|---------|-------------|-------|
| **dbt Core** | Open-source, CLI | Gratuit, self-hosted, idéal pour débuter |
| **dbt Cloud** | SaaS par dbt Labs | UI, scheduler, IDE intégré, collaboration |

### À qui s'adresse dbt ?

- 🔧 **Data Engineers** : Construction et gestion de pipelines de données
- 📊 **Analytics Engineers** : Transformation et modélisation des données
- 📈 **Data Analysts** : Exploitation et analyse des données transformées
- 🏢 **Équipes Data** : Collaboration sur les transformations

---

## 2. Installation et Configuration

### 2.1 Installation

```bash
# Installation de dbt Core avec DuckDB
pip install dbt-core dbt-duckdb

# Ou avec d'autres adapters
pip install dbt-snowflake
pip install dbt-bigquery
pip install dbt-postgres
pip install dbt-redshift
pip install dbt-databricks
```

### 2.2 Initialisation d'un projet

```bash
# Créer un nouveau projet dbt
dbt init nom_du_projet

# Questions posées :
# 1. Quel adapter/database ? (duckdb, postgres, etc.)
# 2. Configuration spécifique à l'adapter
```

### 2.3 Structure créée

```
nom_du_projet/
├── analyses/          # Requêtes SQL ad-hoc pour analyses
├── macros/            # Fonctions Jinja réutilisables
├── models/            # ⭐ Modèles de transformation (SQL + YAML)
├── seeds/             # Fichiers CSV à charger en tables
├── snapshots/         # Captures d'état pour SCD Type 2
├── tests/             # Tests SQL customisés
├── dbt_project.yml    # ⭐ Configuration globale du projet
└── README.md          # Documentation du projet
```

### 2.4 Configuration du profiles.yml

Le fichier `~/.dbt/profiles.yml` (ou local `profiles.yml`) définit les connexions aux bases de données.

**Exemple avec DuckDB :**

```yaml
nom_du_projet:
  target: dev  # Environnement par défaut
  outputs:
    dev:
      type: duckdb
      path: outputs/transformed_data.db
      schema: main
      threads: 4  # Nombre de threads parallèles
    
    prod:
      type: duckdb
      path: /data/prod/warehouse.db
      schema: main
      threads: 8
```

**Exemple avec PostgreSQL :**

```yaml
nom_du_projet:
  target: dev
  outputs:
    dev:
      type: postgres
      host: localhost
      port: 5432
      user: "{{ env_var('DB_USER') }}"
      password: "{{ env_var('DB_PASSWORD') }}"
      dbname: analytics
      schema: dbt_dev
      threads: 4
    
    prod:
      type: postgres
      host: prod-db.company.com
      port: 5432
      user: "{{ env_var('DB_USER') }}"
      password: "{{ env_var('DB_PASSWORD') }}"
      dbname: analytics
      schema: dbt_prod
      threads: 8
```

**Exemple avec Snowflake :**

```yaml
nom_du_projet:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: xy12345.us-east-1
      user: "{{ env_var('SNOWFLAKE_USER') }}"
      password: "{{ env_var('SNOWFLAKE_PASSWORD') }}"
      role: TRANSFORMER
      database: ANALYTICS
      warehouse: TRANSFORMING
      schema: DBT_DEV
      threads: 4
```

### 2.5 Validation de la connexion

```bash
# Vérifier la configuration
dbt debug

# Output attendu :
# Connection test: [OK connection ok]
# All checks passed!
```

### 2.6 Configuration du dbt_project.yml

```yaml
name: 'trajet_taxi_nyc'
version: '1.0.0'
config-version: 2

# Profil à utiliser (doit correspondre au nom dans profiles.yml)
profile: 'trajet_taxi_nyc'

# Chemins importants
model-paths: ["models"]
analysis-paths: ["analyses"]
test-paths: ["tests"]
seed-paths: ["seeds"]
macro-paths: ["macros"]
snapshot-paths: ["snapshots"]

target-path: "target"  # Fichiers compilés
clean-targets:
  - "target"
  - "dbt_packages"

# Configuration des modèles
models:
  trajet_taxi_nyc:
    # Matérialisation par défaut
    +materialized: view
    
    # Organisation par dossiers
    staging:
      +materialized: view
      +schema: staging
    
    intermediate:
      +materialized: table
      +schema: intermediate
    
    marts:
      +materialized: table
      +schema: marts
```

---

## 3. Architecture d'un projet dbt

### 3.1 Architecture recommandée en couches

```
models/
├── staging/           # Couche 1 : Nettoyage et normalisation
│   ├── sources.yml
│   ├── stg_customers.sql
│   ├── stg_orders.sql
│   └── stg_products.sql
│
├── intermediate/      # Couche 2 : Logique métier intermédiaire
│   ├── int_customer_orders.sql
│   └── int_product_metrics.sql
│
└── marts/             # Couche 3 : Modèles finaux pour BI
    ├── finance/
    │   ├── fct_orders.sql
    │   └── dim_customers.sql
    └── marketing/
        └── customer_lifetime_value.sql
```
---

### ÉTAPE 1 : STAGING

**Objectif :** Rendre les données exploitables

**Actions :**
- Renommer `tpep_pickup_datetime` → `pickup_time`
- Convertir le texte en vraie date
- Virer les trajets avec `passenger_count <= 0`
- Standardiser `payment_type` : 1 devient "Credit Card", 2 devient "Cash"

**Résultat :** Une table `stg_taxi_trips` propre, mais encore brute

---

### ÉTAPE 2 : INTERMEDIATE

**Objectif :** Ajouter de la valeur métier

**Actions :**
- Calculer la durée du trajet (arrivée - départ)
- Calculer la vitesse moyenne (distance / durée)
- Joindre avec une table des zones pour avoir le nom du quartier de départ/arrivée
- Créer une colonne "heure de pointe" (oui/non)

**Résultat :** Une table `int_trip_enriched` avec des infos calculées utiles

---

### ÉTAPE 3 : MARTS

**Objectif :** Répondre à des questions métier précises

**Tables créées :**

1. **`fct_daily_revenue`** (pour la finance)
   - Revenus par jour
   - Nombre de trajets par jour
   - Prix moyen par trajet

2. **`dim_popular_zones`** (pour le marketing)
   - Top 20 des zones les plus fréquentées
   - Heure de pointe moyenne
   - Type de clientèle (business/tourisme)

3. **`fct_driver_performance`** (pour les opérations)
   - Nombre de courses par chauffeur
   - Revenu moyen par course
   - Note de satisfaction

**Résultat :** Des tables que l'équipe business peut brancher directement dans Tableau/PowerBI


### 3.2 Principe de séparation des responsabilités

| Couche | Objectif | Matérialisation | Exemple |
|--------|----------|-----------------|---------|
| **Staging** | Nettoyer, typer, renommer | VIEW | Normaliser les noms de colonnes |
| **Intermediate** | Joins, agrégations complexes | TABLE ou VIEW | Joindre commandes + clients |
| **Marts** | Modèles métier finaux | TABLE | Tables pour dashboards BI |

## Pourquoi cette séparation en 3 couches ?

### a. **Maintenance facile**

Si les données brutes changent de format :
- Tu changes juste le STAGING
- Intermediate et Marts continuent de fonctionner

### b. **Réutilisation**

Plusieurs MARTS peuvent utiliser le même INTERMEDIATE :
- `int_trip_enriched` est utilisé par Finance, Marketing ET Opérations

### c. **Performance**

Tu ne recalcules pas tout à chaque fois :
- STAGING (VIEW) : rapide, recalculé à la volée
- INTERMEDIATE (TABLE) : précalculé une fois
- MARTS (TABLE) : prêt à l'emploi pour les dashboards

### d. **Clarté pour l'équipe**

- Les analystes savent qu'ils doivent aller dans **MARTS** pour leurs dashboards
- Les data engineers travaillent dans **STAGING** et **INTERMEDIATE**
- Chacun sa zone, pas de confusion

### 3.3 Exemple de flux de données

```sql
-- staging/stg_orders.sql (VIEW)
{{ config(materialized='view') }}

SELECT 
    order_id,
    customer_id,
    CAST(order_date AS DATE) AS order_date,
    CAST(amount AS DECIMAL(10,2)) AS amount,
    UPPER(TRIM(status)) AS status
FROM {{ source('raw', 'orders') }}
WHERE order_date IS NOT NULL

-- intermediate/int_customer_orders.sql (TABLE)
{{ config(materialized='table') }}

SELECT 
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS total_orders,
    SUM(o.amount) AS total_revenue
FROM {{ ref('stg_customers') }} c
LEFT JOIN {{ ref('stg_orders') }} o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name

-- marts/finance/customer_lifetime_value.sql (TABLE)
{{ config(materialized='table') }}

SELECT 
    customer_id,
    customer_name,
    total_orders,
    total_revenue,
    total_revenue / NULLIF(total_orders, 0) AS avg_order_value
FROM {{ ref('int_customer_orders') }}
WHERE total_orders > 0
```

---

## 4. Les Sources de données

### 4.1 Définir une source

Les sources sont définies dans des fichiers YAML (généralement `sources.yml` dans `models/staging/`).

**Exemple basique :**

```yaml
version: 2

sources:
  - name: raw_data
    description: "Données brutes provenant de la base de production"
    database: raw_db
    schema: public
    
    tables:
      - name: customers
        description: "Table des clients"
        columns:
          - name: customer_id
            description: "Identifiant unique du client"
            tests:
              - unique
              - not_null
      
      - name: orders
        description: "Table des commandes"
        loaded_at_field: created_at
        freshness:
          warn_after: {count: 12, period: hour}
          error_after: {count: 24, period: hour}
```

**Exemple avec DuckDB et Parquet distant :**

```yaml
version: 2

sources:
  - name: tlc_taxi_trips
    description: "Données NYC Taxi & Limousine Commission"
    meta:
      external_location: 'https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2024-01.parquet'
      formatter: oldstyle
    
    tables:
      - name: raw_yellow_trip_data
        description: "Trajets de taxis jaunes - Janvier 2024"
```

### 4.2 Utiliser une source dans un modèle

```sql
SELECT *
FROM {{ source('raw_data', 'customers') }}
```

**Avantages de `source()` vs nom de table directement :**
- ✅ Trackage des dépendances (lineage)
- ✅ Tests de fraîcheur automatiques
- ✅ Documentation centralisée
- ✅ Facilite les migrations de schéma

### 4.3 Sources multiples (plusieurs mois de données)

```yaml
version: 2

sources:
  - name: tlc_taxi_trips
    meta:
      external_location: >
        FROM read_parquet(
          list_transform(
            range(1, 13),
            m -> 'https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2024-' 
                 || lpad(m::text, 2, '0') || '.parquet'
          )
        )
      formatter: oldstyle
    
    tables:
      - name: raw_yellow_trip_data
        description: "Tous les trajets de 2024 (Jan-Dec)"
```

**Explication :**
- `range(1, 13)` génère les nombres de 1 à 12 (mois)
- `lpad(m::text, 2, '0')` formate en "01", "02", ..., "12"
- Charge automatiquement les 12 fichiers Parquet

### 4.4 Tests de fraîcheur (Freshness)

```yaml
sources:
  - name: production
    tables:
      - name: orders
        loaded_at_field: updated_at
        freshness:
          warn_after: {count: 6, period: hour}
          error_after: {count: 24, period: hour}
```

```bash
# Vérifier la fraîcheur des sources
dbt source freshness
```
La fraîcheur mesure si vos données sources sont à jour ou pas.

---

## 5. Les Modèles de données

### 5.1 Qu'est-ce qu'un modèle ?

Un **modèle** est un fichier SQL (`.sql`) qui définit une transformation de données.

**Concepts clés :**
- Chaque modèle = 1 SELECT statement
- dbt crée une table/view dans le warehouse
- Les modèles peuvent référencer d'autres modèles

### 5.2 Référencer d'autres modèles avec `ref()`

```sql
-- models/staging/stg_customers.sql
SELECT 
    customer_id,
    UPPER(customer_name) AS customer_name
FROM {{ source('raw', 'customers') }}

-- models/marts/customer_orders.sql
SELECT 
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS order_count
FROM {{ ref('stg_customers') }} c  -- ← Référence au modèle staging
LEFT JOIN {{ ref('stg_orders') }} o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name
```

**Avantages de `ref()` :**
- ✅ dbt construit automatiquement le DAG (graphe de dépendances)
- ✅ Exécution dans le bon ordre
- ✅ Tests de dépendances circulaires
- ✅ Facilite les environnements (dev/prod)

### 5.3 CTE (Common Table Expressions)

Les CTE sont une **bonne pratique essentielle** dans dbt pour structurer les transformations.

**Exemple simple :**

```sql
-- Sans CTE (difficile à lire)
SELECT 
    customer_id,
    SUM(amount) * 0.8 AS discounted_revenue
FROM orders
WHERE status = 'completed'
GROUP BY customer_id

-- Avec CTE (claire et modulaire)
WITH completed_orders AS (
    SELECT *
    FROM orders
    WHERE status = 'completed'
),

customer_revenue AS (
    SELECT 
        customer_id,
        SUM(amount) AS total_revenue
    FROM completed_orders
    GROUP BY customer_id
)

SELECT 
    customer_id,
    total_revenue * 0.8 AS discounted_revenue
FROM customer_revenue
```

**Exemple complet avec CTE (transformation taxi) :**

```sql
{{ config(materialized='table') }}

-- CTE 1 : Source de données
WITH source_data AS (
    SELECT * EXCLUDE(VendorID, RatecodeID)
    FROM {{ source("tlc_taxi_trips", "raw_yellow_trip_data") }}
),

-- CTE 2 : Filtrage des données invalides
filtered_data AS (
    SELECT * 
    FROM source_data
    WHERE passenger_count > 0
      AND trip_distance > 0
      AND total_amount > 0
      AND tpep_pickup_datetime < tpep_dropoff_datetime
      AND store_and_fwd_flag IN ('N', 'Y')
      AND payment_type IN (1, 2)
),

-- CTE 3 : Transformations métier
transformed_data AS (
    SELECT 
        -- Typage
        CAST(passenger_count AS BIGINT) AS passenger_count,
        
        -- Enrichissement
        CASE 
            WHEN payment_type = 1 THEN 'Credit card'
            WHEN payment_type = 2 THEN 'Cash'
        END AS payment_method,
        
        -- Calculs
        DATEDIFF('minute', tpep_pickup_datetime, tpep_dropoff_datetime) AS trip_duration_minutes,
        trip_distance / NULLIF(DATEDIFF('hour', tpep_pickup_datetime, tpep_dropoff_datetime), 0) AS avg_speed_mph,
        
        -- Toutes les autres colonnes
        * EXCLUDE(passenger_count, payment_type)
    FROM filtered_data
)

SELECT * FROM transformed_data
```

**Avantages des CTE :**
- ✅ Code lisible et maintenable
- ✅ Testable étape par étape
- ✅ Réutilisable
- ✅ Optimisé par le moteur SQL moderne

---

## 6. Matérialisation des modèles

### 6.1 Types de matérialisation

| Type | Description | Use Case | Performance |
|------|-------------|----------|-------------|
| **view** | Vue SQL (requête stockée) | Transformations légères, staging | ⚡ Création rapide, lecture lente |
| **table** | Table physique | Agrégations, modèles finaux | 🐌 Création lente, lecture rapide |
| **incremental** | Ajout incrémental de données | Grandes tables, append-only | ⚡⚡ Très performant |
| **ephemeral** | CTE inline (pas de table créée) | Modèles intermédiaires non matérialisés | ⚡⚡⚡ Aucun stockage |
| **external** | Export vers fichier externe | Export Parquet, CSV | 💾 Création de fichiers |

### 6.2 Configurer la matérialisation

**Dans le modèle (en-tête SQL) :**

```sql
{{ config(materialized='table') }}

SELECT * FROM ...
```

**Dans dbt_project.yml (configuration globale) :**

```yaml
models:
  mon_projet:
    staging:
      +materialized: view
    marts:
      +materialized: table
```

### 6.3 VIEW vs TABLE

```sql
-- VIEW : Recalculée à chaque lecture
{{ config(materialized='view') }}

SELECT 
    customer_id,
    UPPER(customer_name) AS customer_name
FROM {{ source('raw', 'customers') }}

-- TABLE : Données stockées physiquement
{{ config(materialized='table') }}

SELECT 
    customer_id,
    COUNT(*) AS order_count,
    SUM(amount) AS total_revenue
FROM {{ ref('stg_orders') }}
GROUP BY customer_id
```

**Quand utiliser quoi ?**

| Critère | VIEW | TABLE |
|---------|------|-------|
| Transformation simple | ✅ | ❌ |
| Agrégation complexe | ❌ | ✅ |
| Utilisé fréquemment | ❌ | ✅ |
| Besoin d'être à jour en temps réel | ✅ | ❌ |
| Dashboard BI | ❌ | ✅ |

### 6.4 INCREMENTAL (avancé)

Les modèles incrémentaux ajoutent seulement les **nouvelles données** plutôt que de reconstruire toute la table.

```sql
{{ config(
    materialized='incremental',
    unique_key='order_id'
) }}

SELECT *
FROM {{ source('raw', 'orders') }}

{% if is_incremental() %}
    -- Filtre : seulement les nouvelles données
    WHERE created_at > (SELECT MAX(created_at) FROM {{ this }})
{% endif %}
```

**Stratégies incrémentales :**

```sql
{{ config(
    materialized='incremental',
    unique_key='order_id',
    incremental_strategy='merge'  -- ou 'append', 'delete+insert'
) }}
```

### 6.5 EXTERNAL (export de fichiers)

```sql
{{ config(
    materialized='external',
    location='outputs/trips_2024_transformed.parquet',
    format='parquet'
) }}

SELECT *
FROM {{ ref('transform') }}
```

**Formats supportés :**
- Parquet (recommandé pour big data)
- CSV
- JSON

---

## 7. Jinja et Macros

### 7.1 Qu'est-ce que Jinja ?

**Jinja** est un moteur de templating Python utilisé par dbt pour rendre le SQL **dynamique et programmable**.

```sql
-- SQL statique
SELECT * FROM customers WHERE country = 'France'

-- SQL avec Jinja (dynamique)
SELECT * FROM customers WHERE country = '{{ var("country") }}'
```

### 7.2 Syntaxe Jinja essentielle

#### Variables

```sql
{% set payment_methods = ['credit_card', 'cash', 'paypal'] %}

SELECT *
FROM payments
WHERE payment_method IN (
    {% for method in payment_methods %}
        '{{ method }}'{% if not loop.last %},{% endif %}
    {% endfor %}
)

-- Résultat compilé :
-- WHERE payment_method IN ('credit_card', 'cash', 'paypal')
```

#### Conditions

```sql
{% if target.name == 'prod' %}
    SELECT * FROM customers WHERE is_test = FALSE
{% else %}
    SELECT * FROM customers  -- Inclut les données de test en dev
{% endif %}
```

#### Boucles

```sql
SELECT
    order_id,
    {% for i in range(1, 6) %}
        discount_{{ i }}_pct{% if not loop.last %},{% endif %}
    {% endfor %}
FROM orders

-- Résultat :
-- SELECT order_id, discount_1_pct, discount_2_pct, ..., discount_5_pct
```

### 7.3 Macros (fonctions réutilisables)

Les **macros** sont des fonctions Jinja que vous créez pour réutiliser du code.

**Créer une macro (dans `macros/`) :**

```sql
-- macros/cents_to_dollars.sql
{% macro cents_to_dollars(column_name, scale=2) %}
    ROUND(({{ column_name }} / 100.0), {{ scale }})
{% endmacro %}
```

**Utiliser la macro :**

```sql
SELECT 
    order_id,
    {{ cents_to_dollars('amount_cents') }} AS amount_dollars,
    {{ cents_to_dollars('tax_cents', scale=3) }} AS tax_dollars
FROM orders

-- Résultat compilé :
-- SELECT 
--     order_id,
--     ROUND((amount_cents / 100.0), 2) AS amount_dollars,
--     ROUND((tax_cents / 100.0), 3) AS tax_dollars
-- FROM orders
```

### 7.4 Macros avancées

**Générer des colonnes dynamiquement :**

```sql
-- macros/generate_alias_name.sql
{% macro generate_alias_name(custom_alias_name=none, node=none) -%}
    {%- if custom_alias_name is none -%}
        {{ node.name }}
    {%- else -%}
        {{ custom_alias_name | trim }}
    {%- endif -%}
{%- endmacro %}
```

**Macro avec logique complexe :**

```sql
-- macros/grant_select.sql
{% macro grant_select_on_schemas(schemas, role) %}
    {% for schema in schemas %}
        GRANT USAGE ON SCHEMA {{ schema }} TO {{ role }};
        GRANT SELECT ON ALL TABLES IN SCHEMA {{ schema }} TO {{ role }};
    {% endfor %}
{% endmacro %}
```

**Appel :**

```sql
{{ grant_select_on_schemas(['staging', 'marts'], 'analyst_role') }}
```

### 7.5 Packages dbt (macros de la communauté)

**Installer un package :**

```yaml
# packages.yml
packages:
  - package: dbt-labs/dbt_utils
    version: 1.3.0
  
  - package: calogica/dbt_expectations
    version: 0.10.0
```

```bash
dbt deps  # Télécharge les packages
```

**Utiliser les macros du package :**

```sql
SELECT
    {{ dbt_utils.surrogate_key(['customer_id', 'order_date']) }} AS unique_key,
    *
FROM orders

-- Ou

{{ dbt_utils.pivot(
    column='product_category',
    values=dbt_utils.get_column_values(ref('products'), 'product_category'),
    agg='sum',
    cte_name='orders',
    then_value='quantity'
) }}
```

### 7.6 Variables dbt

**Définir dans dbt_project.yml :**

```yaml
vars:
  start_date: '2024-01-01'
  countries: ['France', 'Germany', 'Spain']
```

**Utiliser dans les modèles :**

```sql
SELECT *
FROM orders
WHERE order_date >= '{{ var("start_date") }}'
  AND country IN (
    {% for country in var("countries") %}
        '{{ country }}'{% if not loop.last %},{% endif %}
    {% endfor %}
  )
```

**Override à la ligne de commande :**

```bash
dbt run --vars '{"start_date": "2024-06-01"}'
```

---

## 8. Tests et Qualité des données

### 8.1 Types de tests dans dbt

| Type | Description | Fichier |
|------|-------------|---------|
| **Schema tests** | Tests YAML sur colonnes | `schema.yml` |
| **Data tests** | Tests SQL customisés | `tests/*.sql` |
| **Generic tests** | Tests réutilisables | `tests/generic/*.sql` |

### 8.2 Tests schema (YAML)

**Tests natifs dbt :**

```yaml
version: 2

models:
  - name: customers
    columns:
      - name: customer_id
        tests:
          - unique
          - not_null
      
      - name: status
        tests:
          - accepted_values:
              values: ['active', 'inactive', 'pending']
      
      - name: email
        tests:
          - not_null
          - unique
```

**Tests avec packages (dbt_utils, dbt_expectations) :**

```yaml
version: 2

models:
  - name: orders
    columns:
      - name: amount
        tests:
          - dbt_utils.accepted_range:
              arguments:
                min_value: 0
                max_value: 1000000
      
      - name: order_date
        tests:
          - dbt_expectations.expect_column_values_to_be_between:
              arguments:
                min_value: "'2020-01-01'"
                max_value: "current_date"
      
      - name: customer_id
        tests:
          - relationships:
              to: ref('customers')
              field: customer_id
```

### 8.3 Tests personnalisés (SQL)

**Créer un test custom :**

```sql
-- tests/test_passenger_count_positive.sql
SELECT *
FROM {{ ref('transform') }}
WHERE passenger_count <= 0
   OR passenger_count IS NULL
   OR passenger_count != CAST(passenger_count AS BIGINT)
```

**Logique :** Si la requête **retourne des lignes**, le test **échoue**.

**Autre exemple :**

```sql
-- tests/test_no_duplicate_orders.sql
SELECT 
    order_id,
    COUNT(*) AS nb_duplicates
FROM {{ ref('fct_orders') }}
GROUP BY order_id
HAVING COUNT(*) > 1
```

### 8.4 Tests génériques réutilisables

```sql
-- tests/generic/test_is_email.sql
{% test is_email(model, column_name) %}

SELECT *
FROM {{ model }}
WHERE {{ column_name }} NOT LIKE '%@%.%'
   OR {{ column_name }} IS NULL

{% endtest %}
```

**Utilisation :**

```yaml
models:
  - name: customers
    columns:
      - name: email
        tests:
          - is_email
```

### 8.5 Configuration des tests

```yaml
models:
  - name: customers
    columns:
      - name: email
        tests:
          - unique:
              config:
                severity: warn  # warn ou error
                error_if: ">100"  # Échoue si >100 doublons
                warn_if: ">10"    # Avertit si >10 doublons
```

### 8.6 Exécuter les tests

```bash
# Tous les tests
dbt test

# Tests d'un modèle spécifique
dbt test --select customers

# Tests d'une source
dbt test --select source:raw_data

# Test spécifique
dbt test --select test_name:unique_customers_customer_id

# Tests par tag
dbt test --select tag:finance
```

### 8.7 Store Failures (debug des tests qui échouent)

```yaml
# dbt_project.yml
tests:
  +store_failures: true
  +schema: test_failures
```

Les lignes qui échouent sont stockées dans des tables pour investigation.

---

## 9. Documentation

### 9.1 Documentation dans schema.yml

```yaml
version: 2

models:
  - name: customers
    description: |
      Table centralisée des clients après nettoyage et enrichissement.
      
      **Sources :**
      - CRM Salesforce
      - Base utilisateurs du site web
      
      **Mises à jour :** Quotidiennement à 6h UTC
    
    columns:
      - name: customer_id
        description: "Identifiant unique du client (UUID)"
        tests:
          - unique
          - not_null
      
      - name: lifetime_value
        description: |
          Valeur vie client calculée comme :
          `SUM(order_amount) - SUM(refund_amount)`
```

### 9.2 Documentation dans les modèles SQL

```sql
/*
  Modèle : customer_lifetime_value
  Description : Calcule la LTV de chaque client
  Auteur : Data Team
  Dernière mise à jour : 2024-01-15
*/

{{ config(
    materialized='table',
    tags=['finance', 'kpi']
) }}

WITH customer_orders AS (
    -- Agrégation des commandes par client
    SELECT 
        customer_id,
        SUM(amount) AS total_revenue
    FROM {{ ref('fct_orders') }}
    GROUP BY customer_id
)

SELECT * FROM customer_orders
```

### 9.3 Générer et visualiser la documentation

```bash
# Générer les fichiers de documentation
dbt docs generate

# Lancer le serveur web local
dbt docs serve
```

**Interface générée :**
- 📊 **DAG interactif** : Graphe de dépendances des modèles
- 📖 **Catalogue de données** : Liste tous les modèles, colonnes, tests
- 🔍 **Recherche** : Recherche par nom, description, colonne
- 📈 **Lineage** : Traçabilité des données (d'où viennent-elles ?)

### 9.4 Documentation avancée

**Fichiers markdown custom :**

```markdown
<!-- docs/overview.md -->
{% docs __overview__ %}
# Bienvenue dans le projet Analytics

## Architecture
Notre pipeline suit le pattern **Medallion** :
- **Bronze** : Données brutes
- **Silver** : Données nettoyées
- **Gold** : Agrégations métier
{% enddocs %}
```

**Référencer dans dbt_project.yml :**

```yaml
# dbt_project.yml
asset-paths: ["docs"]
```

**Doc blocks réutilisables :**

```markdown
<!-- docs/descriptions.md -->
{% docs customer_id %}
Identifiant unique du client généré par le CRM.
Format : UUID v4
{% enddocs %}
```

**Utiliser :**

```yaml
models:
  - name: customers
    columns:
      - name: customer_id
        description: "{{ doc('customer_id') }}"
```

---

## 10. Seeds et Snapshots

### 10.1 Seeds (fichiers CSV statiques)

Les **seeds** sont des fichiers CSV versionnés avec Git et chargés en tables.

**Use cases :**
- Petites tables de référence (pays, catégories)
- Mappings manuels
- Configuration métier

**Exemple :**

```csv
# seeds/country_codes.csv
country_code,country_name,continent
FR,France,Europe
US,United States,North America
JP,Japan,Asia
```

```bash
# Charger les seeds
dbt seed

# Créer une table "country_codes" dans le warehouse
```

**Utiliser dans un modèle :**

```sql
SELECT 
    o.order_id,
    c.country_name,
    c.continent
FROM {{ ref('orders') }} o
LEFT JOIN {{ ref('country_codes') }} c 
    ON o.country_code = c.country_code
```

**Configuration :**

```yaml
# dbt_project.yml
seeds:
  mon_projet:
    country_codes:
      +schema: reference
      +column_types:
        country_code: varchar(2)
```

### 10.2 Snapshots (SCD Type 2)

Les **snapshots** capturent l'évolution des données dans le temps (Slowly Changing Dimensions).

**Exemple de snapshot :**

```sql
-- snapshots/customers_snapshot.sql
{% snapshot customers_snapshot %}

{{
    config(
      target_schema='snapshots',
      unique_key='customer_id',
      strategy='timestamp',
      updated_at='updated_at'
    )
}}

SELECT * FROM {{ source('raw', 'customers') }}

{% endsnapshot %}
```

**Résultat :**

| customer_id | name | status | updated_at | dbt_valid_from | dbt_valid_to |
|-------------|------|--------|------------|----------------|--------------|
| 1 | Alice | active | 2024-01-01 | 2024-01-01 | 2024-01-15 |
| 1 | Alice | inactive | 2024-01-15 | 2024-01-15 | NULL |

**Exécuter les snapshots :**

```bash
dbt snapshot
```

**Stratégies :**

1. **Timestamp** : Utilise une colonne `updated_at`
2. **Check** : Compare toutes les colonnes pour détecter les changements

```sql
{% snapshot customers_snapshot %}
{{
    config(
      target_schema='snapshots',
      unique_key='customer_id',
      strategy='check',
      check_cols=['name', 'status', 'email']
    )
}}

SELECT * FROM {{ source('raw', 'customers') }}

{% endsnapshot %}
```

---

## 11. Bonnes pratiques

### 11.1 Naming conventions

```
Couche          Préfixe    Exemple
─────────────────────────────────────────
Staging         stg_       stg_customers
Intermediate    int_       int_customer_orders
Marts - Fact    fct_       fct_orders
Marts - Dim     dim_       dim_customers
```

### 11.2 Organisation des dossiers

```
models/
├── staging/
│   ├── crm/
│   │   ├── sources.yml
│   │   ├── stg_crm__customers.sql
│   │   └── stg_crm__leads.sql
│   └── payments/
│       ├── sources.yml
│       └── stg_payments__transactions.sql
│
├── intermediate/
│   └── int_customer_metrics.sql
│
└── marts/
    ├── finance/
    │   ├── schema.yml
    │   ├── fct_orders.sql
    │   └── dim_customers.sql
    └── marketing/
        └── customer_segments.sql
```

### 11.3 Style SQL

```sql
-- ✅ BON
SELECT 
    customer_id,
    UPPER(customer_name) AS customer_name,
    SUM(order_amount) AS total_revenue
FROM {{ ref('stg_orders') }}
WHERE order_date >= '2024-01-01'
GROUP BY 
    customer_id,
    customer_name

-- ❌ MAUVAIS
SELECT customer_id, UPPER(customer_name) AS customer_name, SUM(order_amount) AS total_revenue FROM {{ ref('stg_orders') }} WHERE order_date >= '2024-01-01' GROUP BY customer_id, customer_name
```

### 11.4 DRY avec macros

```sql
-- ❌ Répétitif
SELECT 
    CAST(created_at AS DATE) AS created_date,
    CAST(updated_at AS DATE) AS updated_date,
    CAST(deleted_at AS DATE) AS deleted_date
FROM table

-- ✅ Avec macro
{% macro cast_to_date(column) %}
    CAST({{ column }} AS DATE)
{% endmacro %}

SELECT 
    {{ cast_to_date('created_at') }} AS created_date,
    {{ cast_to_date('updated_at') }} AS updated_date,
    {{ cast_to_date('deleted_at') }} AS deleted_date
FROM table
```

### 11.5 Utiliser des tags

```yaml
models:
  - name: fct_orders
    config:
      tags: ['finance', 'daily']
```

```bash
# Exécuter uniquement les modèles finance
dbt run --select tag:finance

# Exclure certains tags
dbt run --exclude tag:deprecated
```

### 11.6 Variables d'environnement

```yaml
# profiles.yml
my_project:
  outputs:
    prod:
      type: snowflake
      account: "{{ env_var('SNOWFLAKE_ACCOUNT') }}"
      user: "{{ env_var('SNOWFLAKE_USER') }}"
      password: "{{ env_var('SNOWFLAKE_PASSWORD') }}"
```

```bash
export SNOWFLAKE_ACCOUNT=xy12345
export SNOWFLAKE_USER=dbt_user
export SNOWFLAKE_PASSWORD=secret123

dbt run
```

---

## 12. Commandes dbt essentielles

### 12.1 Commandes de base

```bash
# Initialiser un projet
dbt init nom_projet

# Vérifier la configuration
dbt debug

# Installer les packages
dbt deps

# Compiler (sans exécuter)
dbt compile

# Exécuter les modèles
dbt run

# Exécuter les tests
dbt test

# Charger les seeds
dbt seed

# Capturer les snapshots
dbt snapshot

# Générer la documentation
dbt docs generate

# Servir la documentation
dbt docs serve

# Nettoyer les fichiers compilés
dbt clean
```

### 12.2 Sélection de modèles

```bash
# Un modèle spécifique
dbt run --select customers

# Plusieurs modèles
dbt run --select customers orders

# Un modèle et ses descendants (downstream)
dbt run --select customers+

# Un modèle et ses ancêtres (upstream)
dbt run --select +customers

# Toute la chaîne de dépendances
dbt run --select +customers+

# Par dossier
dbt run --select staging.crm.*

# Par tag
dbt run --select tag:finance

# Combinaisons
dbt run --select staging.crm.*,tag:daily

# Exclure
dbt run --exclude tag:deprecated
```

### 12.3 Modes d'exécution

```bash
# Full refresh (recrée les tables incrémentales)
dbt run --full-refresh

# Exécution parallèle (4 threads)
dbt run --threads 4

# Mode fail-fast (arrête à la première erreur)
dbt run --fail-fast

# Target spécifique (prod, dev)
dbt run --target prod

# Variables custom
dbt run --vars '{"key": "value"}'
```

### 12.4 Debug et logs

```bash
# Voir le SQL compilé
dbt compile --select model_name
cat target/compiled/project/models/model_name.sql

# Logs détaillés
dbt run --debug

# Logs dans un fichier
dbt run > dbt_run.log 2>&1
```

### 12.5 CI/CD

```bash
# Vérifier que le projet compile
dbt compile

# Valider la configuration
dbt debug

# Lancer les tests seulement
dbt test

# Pipeline complet
dbt deps && dbt seed && dbt run && dbt test
```

---

## 13. Exemple de projet complet

### Structure finale

```
taxi_nyc_analytics/
├── models/
│   ├── staging/
│   │   ├── sources.yml
│   │   └── stg_taxi_trips.sql
│   ├── intermediate/
│   │   └── int_trip_metrics.sql
│   └── marts/
│       ├── schema.yml
│       ├── fct_trips.sql
│       └── dim_locations.sql
├── tests/
│   └── test_passenger_count_positive.sql
├── macros/
│   └── calculate_speed.sql
├── seeds/
│   └── location_zones.csv
├── snapshots/
│   └── taxi_fares_snapshot.sql
├── dbt_project.yml
├── profiles.yml
└── packages.yml
```

### Workflow quotidien

```bash
# 1. Installer les dépendances (première fois)
dbt deps

# 2. Charger les seeds (tables de référence)
dbt seed

# 3. Exécuter les modèles
dbt run

# 4. Capturer les snapshots
dbt snapshot

# 5. Tester la qualité
dbt test

# 6. Générer la doc
dbt docs generate && dbt docs serve
```

---

## Ressources supplémentaires

- 📖 [Documentation officielle dbt](https://docs.getdbt.com/)
- 🎓 [dbt Learn (cours gratuits)](https://learn.getdbt.com/)
- 💬 [Slack dbt Community](https://www.getdbt.com/community/join-the-community/)
- 📦 [dbt Package Hub](https://hub.getdbt.com/)
- 🎥 [YouTube dbt Labs](https://www.youtube.com/c/dbtLabs)

---

**Bon apprentissage avec dbt ! 🚀**