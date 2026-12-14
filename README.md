# SmartParcel — TMS de messagerie e-commerce

Application de gestion et d'optimisation du transport de messagerie e-commerce, réalisée à partir du cahier des charges fonctionnel SmartParcel v2.0 (EHTP, 2026–2027) et des diagrammes métier 00 à 16.

## Architecture technique
- Frontend : React 18 + Vite
- API : Python FastAPI
- ORM : SQLAlchemy 2
- Base de données : SQLite pour démarrage local ; PostgreSQL pour le schéma cible
- Documentation API : Swagger / OpenAPI via `/docs`

## Modules métier visés
1. CORE : authentification, utilisateurs, rôles, permissions, hubs, partenaires, audit et notifications.
2. M1 E-commerce : marchands, contrats, services, tarifs versionnés, devis, commandes, expéditions et colis.
3. M2 Messagerie : collecte, réception, tri, groupage, transferts, livraison, preuve, échecs, retours et tracking.
4. M3 Transport : flotte, chauffeurs, besoins, optimisation, validation des plans, voyages, GPS et sous-traitance.
5. M4 Achats : fournisseurs, articles, stocks, demandes, commandes et réceptions.
6. M5 Finance : factures, paiements, COD, caisses, reversements, trésorerie, budgets et coûts ABC.
7. M6 Data : KPI, rentabilité, prévisions, scénarios, anomalies et recommandations.

## Lancer l'application

### Backend
```bash
cd backend
python -m venv .venv
# Windows : .venv\\Scripts\\activate
# macOS/Linux : source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```
API : http://localhost:8000  
Swagger : http://localhost:8000/docs

### Frontend
Dans un deuxième terminal à la racine :
```bash
npm install
npm run dev
```
Frontend : http://localhost:5173

Les hubs Casablanca, Fès et Marrakech sont initialisés automatiquement par le prototype API.

## Base de données PostgreSQL

Le schéma relationnel cible est fourni dans :
- `database/schema.sql`
- `docs/SQL_SCHEMA.md`

### Initialisation sous Windows (méthode simple)

1. Installe PostgreSQL et conserve le mot de passe du compte `postgres`.
2. Télécharge/clône ce dépôt sur ton ordinateur.
3. Vérifie que les commandes `psql` et `createdb` sont accessibles dans le terminal (dossier `bin` de PostgreSQL ajouté au PATH Windows).
4. Ouvre le dossier `database` et double-clique sur `setup_windows.bat`.
5. Saisis le mot de passe PostgreSQL si demandé.

Le script crée la base `smartparcel`, puis exécute automatiquement `schema.sql`. Il est destiné à une nouvelle base : **ne le relance pas si la base `smartparcel` existe déjà**, car le schéma peut être déjà installé.

### Initialisation manuelle (CMD ou PowerShell)

Depuis la racine du dépôt :
```bash
createdb -U postgres smartparcel
psql -v ON_ERROR_STOP=1 -U postgres -d smartparcel -f database/schema.sql
```

Pour configurer le backend, définir la variable d'environnement :
```text
DATABASE_URL=postgresql+psycopg://utilisateur:mot_de_passe@localhost:5432/smartparcel
```

Remplacer `utilisateur` et `mot_de_passe` par les identifiants PostgreSQL locaux. Le schéma SQL constitue la structure cible ; le prototype API actuel n'est pas encore entièrement migré vers PostgreSQL.

## Processus documentés
Les diagrammes fournis couvrent notamment : vue globale, compte marchand, catalogue et tarifs, devis et commande, acheminement, collecte, réception et contrôle, tri et groupage, transfert inter-hubs, livraison/COD, retours, traçabilité, interface transport, sous-traitance, finance COD et géolocalisation GPS.

## État de réalisation
Le dépôt contient un prototype opérationnel centré sur les premiers flux de messagerie (hubs, création colis/expédition, collecte, réception/scan, transfert, tentatives de livraison, preuve et historique de tracking). Le schéma SQL décrit la cible complète des six modules. Les écrans et services métier encore non branchés, l'authentification/autorisation complète, l'optimisation réelle, les migrations Alembic, les tests et la conformité réglementaire doivent être achevés avant une mise en production.

Les données de démonstration ne constituent pas des résultats réels. Les intégrations GPS, paiement, cartographie et imports de fichiers nécessitent des services et identifiants dédiés.
