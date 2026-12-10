# Forecast 2.0 : pipeline ELT de données météorologiques

Projet Data Engineer pour **GreenAndCoop**, fournisseur coopératif d'électricité renouvelable (Hauts-de-France).
Objectif : ingérer, transformer et fiabiliser des données de stations météo semi-professionnelles
(InfoClimat, Weather Underground) pour améliorer les modèles de prévision de la demande électrique.

## Architecture

```
Sources météo  →  Airbyte  →  PostgreSQL  →  DBT  →  données prêtes pour la Data Science
(InfoClimat,      (extraction  (stockage)    (transformation,
 Weather Underground) + chargement)           tests, documentation)
```

| Composant | Rôle | Version |
|---|---|---|
| Docker / Docker Compose | Conteneurisation de tout l'environnement | Docker Desktop |
| PostgreSQL | Base de données | 16 |
| Airbyte | Ingestion des sources (ELT) | 0.50.33 (Docker Compose) |
| DBT | Transformation, tests et documentation | dbt-core 1.8.3 + dbt-postgres 1.8.2 |

> Déploiement cible : PostgreSQL sur AWS (voir étapes suivantes). L'environnement local sert de socle de développement.

## Structure du projet

```
.
├── docker-compose.yml     # PostgreSQL + DBT
├── .env                   # identifiants PostgreSQL (non versionné)
├── .gitignore
├── dbt/
│   ├── Dockerfile         # image DBT arm64 (python:3.11-slim + dbt épinglé)
│   ├── profiles.yml       # connexion DBT → PostgreSQL (non versionné)
│   ├── .user.yml          # généré par DBT (non versionné)
│   ├── logs/              # journaux DBT (générés, non versionnés)
│   └── forecast/          # projet DBT
│       ├── dbt_project.yml
│       ├── analyses/      # requêtes d'analyse
│       ├── logs/          # journaux d'exécution (générés, non versionnés)
│       ├── macros/        # macros SQL réutilisables
│       ├── models/        # modèles de transformation (staging, marts)
│       ├── seeds/         # données de référence (CSV)
│       ├── snapshots/     # historisation
│       ├── target/        # SQL compilé et artefacts DBT (générés, non versionnés)
│       └── tests/         # tests de qualité personnalisés
├── airbyte/               # dépôt airbyte-platform v0.50.33 (non versionné)
└── README.md
```

## Installation

### 1. Variables d'environnement

Créer un fichier `.env` à la racine :

```env
POSTGRES_USER=greenandcoop
POSTGRES_PASSWORD=<votre_mot_de_passe>
POSTGRES_DB=forecast
```

Le mot de passe doit être identique dans `dbt/profiles.yml`.

### 2. Image DBT (`dbt/Dockerfile`)

```dockerfile
FROM python:3.11-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

RUN pip install --no-cache-dir "dbt-core==1.8.3" "dbt-postgres==1.8.2"

WORKDIR /usr/app
ENTRYPOINT ["tail", "-f", "/dev/null"]

```

### 3. PostgreSQL + DBT

```bash
docker compose up -d
docker compose ps        # les deux conteneurs doivent être "healthy"
```

### 4. Airbyte

```bash
git clone --depth 1 --branch v0.50.33 https://github.com/airbytehq/airbyte-platform.git airbyte
cd airbyte
docker compose up -d
```

Interface : http://localhost:8000 (identifiants par défaut : `airbyte` / `password`).

## Vérifications

```bash
# Connexion à PostgreSQL
docker exec -it forecast_postgres psql -U greenandcoop -d forecast -c "SELECT version();"

# Version et architecture de DBT
docker exec -it forecast_dbt dbt --version     # Core 1.8.3, postgres 1.8.2
docker exec -it forecast_dbt uname -m          # aarch64

# Connexion DBT → PostgreSQL
docker exec -it forecast_dbt dbt debug --project-dir /usr/app/forecast
# attendu : "All checks passed!"
```

## Réseau

- DBT → PostgreSQL : hôte `postgres` (réseau Docker `forecast_net`).
- Airbyte → PostgreSQL : hôte `host.docker.internal`, port `5432` (projets Compose distincts).

## Commandes utiles

```bash
docker compose up -d          # démarrer
docker compose down           # arrêter (données conservées)
docker compose down -v        # tout supprimer, volumes compris (perte des données)
docker exec -it forecast_dbt dbt run --project-dir /usr/app/forecast
```

forecast/
│
├── models/
│   ├── staging/
│   ├── intermediate/
│   └── marts/
│       ├── fct_weather_observations.sql
│       ├── dim_weather_stations.sql
│       ├── dim_weather_sources.sql
│       ├── dim_date.sql
│       └── schema.yml
│
├── tests/
│   │
│   ├── staging/
│   │   ├── stg_infoclimat_no_duplicates.sql
│   │   ├── stg_weather_underground_fr_no_duplicates.sql
│   │   └── stg_weather_underground_be_no_duplicates.sql
│   │
│   ├── intermediate/
│   │   ├── int_weather_all_invalid_values.sql
│   │   ├── int_weather_all_outlier_flags_consistency.sql
│   │   └── int_weather_all_no_duplicates.sql
│   │
│   └── marts/
│       │
│       ├── fct_weather_observations_no_duplicates.sql
│       ├── fct_weather_observations_invalid_keys.sql
│       ├── fct_weather_observations_station_fk.sql
│       ├── fct_weather_observations_source_fk.sql
│       ├── fct_weather_observations_date_fk.sql
│       ├── fct_weather_observations_keys_consistency.sql
│       ├── fct_weather_observations_observation_key.sql
│       │
│       ├── dim_weather_stations_invalid_keys.sql
│       ├── dim_weather_stations_no_duplicates.sql
│       ├── dim_weather_stations_key_consistency.sql
│       │
│       ├── dim_weather_sources_invalid_keys.sql
│       ├── dim_weather_sources_no_duplicates.sql
│       ├── dim_weather_sources_key_consistency.sql
│       │
│       ├── dim_date_invalid_keys.sql
│       ├── dim_date_no_duplicates.sql
│       ├── dim_date_key_consistency.sql
│       └── dim_date_attributes_consistency.sql
│
└── dbt_project.yml



