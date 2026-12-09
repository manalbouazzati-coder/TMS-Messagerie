# SmartParcel — TMS Messagerie

Application de gestion des opérations de messagerie e-commerce, construite à partir des processus métier Draw.io et de l'architecture fonctionnelle fournis.

## Structure
- frontend : React + Vite (interface, formulaires et client API)
- backend : FastAPI + SQLAlchemy
- base de données : SQLite par défaut ; PostgreSQL configurable
- docs : synthèse des 10 processus et documentation API

## Démarrage du frontend
Prérequis : Node.js 18+ et npm.

    npm install
    npm run dev

Vite ouvre l'application sur http://localhost:5173.

## Démarrage du backend
Dans un deuxième terminal :

    cd backend
    python -m venv .venv
    # Windows : .venv\Scripts\activate
    # macOS/Linux : source .venv/bin/activate
    pip install -r requirements.txt
    uvicorn app.main:app --reload

API : http://localhost:8000  
Documentation interactive : http://localhost:8000/docs

Le backend initialise les hubs Casablanca, Fès et Marrakech au premier démarrage. SQLite est utilisé par défaut. Pour PostgreSQL, définir DATABASE_URL (voir backend/.env.example).

## Fonctions P1 déjà amorcées
- Référentiel des hubs
- Création d'expédition et de colis avec code-barres unique
- Demandes de collecte
- Ouverture d'une réception et scan des colis
- Ordres de transfert inter-hubs
- Tentatives de livraison et preuve de livraison
- Historique des événements de tracking
- Tableau de bord alimenté par l'API

## Processus métier
La navigation suit les 10 diagrammes :
0. Vue globale
1. Commande et création colis
2. Planification des tournées
3. Ramassage
4. Réception et tri au hub
5. Convoyage entre hubs
6. Livraison et points relais
7. Échecs et retours
8. Contrats sous-traitants
9. Paiement et reversement

La synthèse est dans docs/PROCESSUS.md. Les règles et priorités P1/P2/P3 sont décrites dans le PDF d'architecture d'origine.

## État du projet et limites
C'est une première version de développement, pas un logiciel prêt pour la production. Les modules de planification avancée, gestion des contrats, finance, incidents/retours détaillés, authentification et rôles, tests automatisés, migrations, stockage sécurisé des preuves et intégrations externes restent à développer. Les données réelles ne sont pas fournies par cette version.

Les documents originaux Draw.io et PDF doivent être conservés dans docs/sources/. Ils ne sont pas encore présents dans le dépôt : la synthèse documentaire ne les remplace pas.
