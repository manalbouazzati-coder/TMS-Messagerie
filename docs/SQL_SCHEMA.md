# Schéma SQL SmartParcel

Le fichier `database/schema.sql` définit le schéma cible PostgreSQL de SmartParcel à partir du cahier des charges fonctionnel v2.0 et des diagrammes de processus 00 à 16.

## Installation

1. Créer une base PostgreSQL vide, par exemple `smartparcel`.
2. Exécuter le script avec un compte autorisé :

```bash
psql -U postgres -d smartparcel -f database/schema.sql
```

3. Configurer le backend avec une URL SQLAlchemy :

```env
DATABASE_URL=postgresql+psycopg://utilisateur:mot_de_passe@localhost:5432/smartparcel
```

## Couverture

- CORE : utilisateurs, rôles, permissions, partenaires, employés, notifications, audit et idempotence.
- M1 : services, options, contrats, versions tarifaires, devis, commandes, expéditions et colis.
- M2 : demandes de collecte, étapes de parcours, réceptions, scans, tri, incidents, tentatives, preuves, retours et tracking.
- M3 : chauffeurs, véhicules, besoins transport, plans, arrêts, voyages, affectations colis, positions GPS et sous-traitants.
- M4 : articles, stocks par hub, demandes et commandes d'achat, réceptions.
- M5 : factures, paiements, COD, caisses, remises, reversements, dépenses, budgets et imputation ABC.
- M6 : définitions KPI, snapshots, prévisions et recommandations soumises à validation humaine.

## Règles importantes intégrées

- Code-barres unique pour chaque colis.
- Statuts et événements de tracking conservés dans l'historique.
- Capacité et limites opérationnelles à contrôler dans le service métier avant validation d'un plan (75 points maximum par tournée selon le CdCF).
- Aucun voyage ne doit être créé avant approbation du plan.
- Les fonds COD sont distincts du chiffre d'affaires et de la trésorerie libre.
- Les reversements et événements financiers doivent être idempotents.
- Les tarifs publiés sont versionnés ; les factures émises ne sont pas modifiées.
- Les recommandations analytiques nécessitent une approbation humaine.

## Important

Ce schéma est le modèle relationnel cible. Le prototype FastAPI actuel utilise encore une partie réduite des tables SQLAlchemy et peut démarrer en SQLite pour les essais locaux. Le branchement de toutes les tables, les migrations versionnées (Alembic), les règles transactionnelles et les tests de recette sont des étapes d'intégration nécessaires avant un usage réel. Les contrôles impliquant plusieurs tables (par exemple l'absence de chevauchement de tarifs publiés, l'approbation séparée d'une remise de caisse ou la validation de capacité) doivent aussi être appliqués dans les services backend, pas seulement dans le schéma SQL.
