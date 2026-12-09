# API – premiers endpoints

Base URL : http://localhost:8000

| Méthode | Route | Fonction |
|---|---|---|
| GET | /health | Vérification |
| GET/POST | /api/hubs | Consulter/créer un hub |
| GET/POST | /api/parcels | Consulter/créer un colis |
| PATCH | /api/parcels/{id}/status | Modifier le statut et journaliser l'événement |
| GET | /api/parcels/{id}/tracking | Historique de tracking |
| GET/POST | /api/pickups | Demandes de collecte |
| POST | /api/receipts | Ouvrir une réception |
| POST | /api/receipts/{id}/scan | Scanner un colis au hub |
| GET/POST | /api/transfers | Ordres de transfert |
| GET/POST | /api/delivery-attempts | Tentatives et preuves |

La documentation Swagger est disponible sur /docs.
