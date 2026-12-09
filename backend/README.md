# API TMS Messagerie

API FastAPI + SQLAlchemy. Le schéma couvre hubs, expéditions/colis (références du module E-commerce), collectes, réceptions et scans, transferts, tentatives, preuves de livraison et événements de tracking.

## Démarrage

    cd backend
    python -m venv .venv
    # Windows : .venv\\Scripts\\activate
    # macOS/Linux : source .venv/bin/activate
    pip install -r requirements.txt
    uvicorn app.main:app --reload

API : http://localhost:8000 ; Swagger : http://localhost:8000/docs

SQLite est activé par défaut. DATABASE_URL permet de passer à PostgreSQL (voir .env.example).

## À compléter avant production
Authentification et rôles, migrations Alembic, tests automatisés, stockage sécurisé des photos POD, intégration E-commerce, optimisation réelle des tournées, gestion des ressources et contrôles transactionnels avancés.
